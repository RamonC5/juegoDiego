#!/usr/bin/env python3
"""Measure rendered subject against its own registered background and alpha.
Not a claim of accessibility certification. Coordinates are render pixels.
"""
import argparse, csv
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, maximum_filter, minimum_filter


def load(path):
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float32) / 255


def luminance(rgb):
    linear = np.where(rgb <= .04045, rgb / 12.92, ((rgb + .055) / 1.055) ** 2.4)
    return linear @ np.array([.2126, .7152, .0722])


def contrast(a, b):
    return (np.maximum(a, b) + .05) / (np.minimum(a, b) + .05)


def measure(directory, resolution):
    for alpha_path in sorted(directory.glob("*-alfa.png")):
        name = alpha_path.name.removesuffix("-alfa.png")
        paths = {k: directory / f"{name}-{k}.png" for k in ("base", "v9", "fondo")}
        if not all(p.is_file() for p in paths.values()):
            continue
        alpha = np.asarray(Image.open(alpha_path).convert("RGBA"))[:, :, 3] / 255
        solid = alpha >= .85
        edge = solid & (distance_transform_edt(alpha >= .12) <= (3 if resolution == "normal" else 2))
        if not np.any(edge):
            yield dict(resolution=resolution, sample=name, status="no-alpha-edge")
            continue
        rgb = {k: load(p) for k, p in paths.items()}
        lum = {k: luminance(v) for k, v in rgb.items()}
        # Independent control: visible sprite coverage from before and after;
        # compare against projected alpha. Small deficits are natural when the
        # material nearly equals the background but detect gross misalignment.
        diff = np.maximum(abs(rgb["base"] - rgb["fondo"]).max(2), abs(rgb["v9"] - rgb["fondo"]).max(2))
        visible = float(np.mean(diff[solid] > 4/255))
        values = dict(resolution=resolution, sample=name, status="ok" if visible > .7 else "occluded-or-misaligned",
                      edge_pixels=int(edge.sum()), alpha_pixels=int(solid.sum()), visible_fraction=round(visible,3),
                      changed_fraction=round(float(np.mean(abs(rgb["v9"]-rgb["base"]).max(2)[solid] > 12/255)),3))
        # Dual-edge test: at a contour sample, a local solid light/dark pair
        # of the actual sprite (not the background) must itself reach 3:1;
        # at least one of the pair must also reach 3:1 against this background.
        for key in ("base", "v9"):
            y = lum[key]
            b = lum["fondo"]
            ratios = contrast(y,b)[edge]
            radius = 5 if resolution == "normal" else 3
            lo = minimum_filter(np.where(solid,y,np.inf),size=radius)
            hi = maximum_filter(np.where(solid,y,-np.inf),size=radius)
            lo,hi,b = lo[edge],hi[edge],b[edge]
            pair = ((hi+.05)/(lo+.05) >= 3) & (np.maximum(contrast(lo,b),contrast(hi,b)) >= 3)
            values.update({f"{key}_median":round(float(np.median(ratios)),3),
                f"{key}_p10":round(float(np.percentile(ratios,10)),3),
                f"{key}_direct":round(float(np.mean(ratios>=3)),3),
                f"{key}_effective":round(float(np.mean((ratios>=3)|pair)),3)})
        yield values


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--normal", type=Path, required=True)
    parser.add_argument("--compact", type=Path, required=True)
    parser.add_argument("--csv", type=Path,required=True)
    args = parser.parse_args()
    rows = list(measure(args.normal,"normal")) + list(measure(args.compact,"compact"))
    fields = list(dict.fromkeys(k for row in rows for k in row))
    with args.csv.open("w",newline="") as out:
        writer=csv.DictWriter(out,fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)
    for mode in ("normal","compact"):
        good=[r for r in rows if r["resolution"]==mode and r["status"]=="ok"]
        if good:
            print(mode, "valid",len(good),"of",sum(r["resolution"]==mode for r in rows),
                "mean direct",np.mean([r["base_direct"] for r in good]),"->",np.mean([r["v9_direct"] for r in good]),
                "mean effective",np.mean([r["base_effective"] for r in good]),"->",np.mean([r["v9_effective"] for r in good]),
                "target >= 80%",sum(r["base_effective"]>=.8 for r in good),"->",sum(r["v9_effective"]>=.8 for r in good))
            print("lowest effective",[(r["sample"],r["base_effective"],r["v9_effective"]) for r in sorted(good,key=lambda r:r["v9_effective"])[:10]])

if __name__=="__main__":
    main()
