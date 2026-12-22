#!/usr/bin/env python3
"""Summarize two real GL travel CSVs without treating distinct routes alike.

Inputs are user://ruinas-live-travel.csv from study_ruins_live_travel.gd
using separate temporary profiles. No third-party dependencies. Real-time
percentiles describe the renderer/host tested, never Android device FPS.
"""
from __future__ import annotations

import argparse
import csv
import math
import statistics
from collections import defaultdict
from pathlib import Path


METRICS = (
    "draw_calls", "render_objects", "total_objects", "resources", "nodes",
    "static_MiB", "texture_MiB", "video_MiB", "frame_ms", "process_ms", "physics_ms",
    "physics_active", "physics_pairs", "physics_islands",
)
TEXT = {"mechanism", "site"}


def percentile(values, p):
    ordered = sorted(values)
    if not ordered:
        return float("nan")
    return ordered[max(0, min(len(ordered) - 1, math.ceil(len(ordered) * p) - 1))]


def read(path):
    with Path(path).open(newline="", encoding="utf-8") as source:
        raw = csv.DictReader(source)
        rows = []
        for raw_row in raw:
            # Accept a partially written final line only when examining a
            # running profile; it is not included in the measurements.
            if None in raw_row.values():
                continue
            try:
                rows.append({k: v if k in TEXT else float(v) for k, v in raw_row.items()})
            except (TypeError, ValueError):
                continue
    if not rows:
        raise ValueError(f"No rendered frame samples in {path}")
    return rows


def active(rows):
    return [r for r in rows if not r["paused"] and r["frame_ms"] > 0.0]


def moving(rows):
    return [r for r in active(rows) if abs(r["vx"]) > 100.0]


def triplet(rows, field):
    v = [r[field] for r in rows]
    return "/".join(f"{a:.2f}" for a in (statistics.median(v), percentile(v, .95), max(v)))


def spatial_cells(rows):
    boxes = defaultdict(list)
    for r in moving(rows):
        # Only physically identical horizontal supports, same spatial
        # 120px interval, facing travel direction and camera room label.
        # New route sites and active warning geometry are excluded from
        # this apples-to-apples subset; fauna may still be different.
        if r["floor"] != 1 or r["support_w"] <= 0 or r["site"] != "none" or r["warning"]:
            continue
        support = tuple(round(r[k], 1) for k in ("support_x", "support_y", "support_w", "support_h"))
        if abs(r["y"] - support[1]) > 5.0:
            continue
        key = (int(r["phase"]), support, math.floor(r["x"] / 120.0), 1 if r["vx"] > 0 else -1, r["mechanism"])
        boxes[key].append(r)
    return boxes


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline")
    parser.add_argument("candidate")
    parser.add_argument("--min-cell-frames", type=int, default=5)
    args = parser.parse_args()
    base, candidate = read(args.baseline), read(args.candidate)
    print("\n### Moving gameplay samples (median/p95/peak)")
    for label, rows in (("baseline", base), ("candidate", candidate)):
        for phase in sorted({int(r["phase"]) for r in rows}):
            subset = [r for r in rows if int(r["phase"]) == phase]
            play = active(subset)
            motion = moving(subset)
            if not motion:
                continue
            print(f"\n{label} 3-{phase}: rendered={len(subset)}, active={len(play)}, moving={len(motion)}, x_max={max(r['x'] for r in subset):.2f}, orphan_peak={max(r['orphans'] for r in subset):.0f}")
            for field in METRICS:
                print(f"  {field}: {triplet(motion, field)}")
    b, c = spatial_cells(base), spatial_cells(candidate)
    matches = [key for key, values in b.items() if len(values) >= args.min_cell_frames and len(c.get(key, ())) >= args.min_cell_frames]
    print("\n### Common physical-support cells (equal weight per location)")
    print("Each cell uses an identical support rectangle, 120px X bin, movement direction and mechanism label.")
    print("Warning-active and revision-exclusive site cells are excluded; identical enemy state is not assumed.")
    for phase in (1, 2, 3):
        keys = [k for k in matches if k[0] == phase]
        if not keys:
            continue
        total_b = sum(len(b[k]) for k in keys)
        total_c = sum(len(c[k]) for k in keys)
        print(f"\n3-{phase}: {len(keys)} matched cells, n={total_b}/{total_c} frames baseline/candidate")
        for field in METRICS:
            bm = [statistics.median(r[field] for r in b[k]) for k in keys]
            cm = [statistics.median(r[field] for r in c[k]) for k in keys]
            delta = [y - x for x, y in zip(bm, cm)]
            print(f"  {field}: location-median baseline={statistics.median(bm):.2f} candidate={statistics.median(cm):.2f}, paired delta median={statistics.median(delta):+.2f}, p95={percentile(delta,.95):+.2f}, max={max(delta):+.2f}")
    print("\nFrame-time values are descriptive for the exact rendering backend/host. The fixed simulation clock is not device FPS.")


if __name__ == "__main__":
    main()
