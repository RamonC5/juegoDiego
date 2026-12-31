#!/usr/bin/env python3
"""Auditoría de copia V4 y de la película que realmente se distribuye.

Offline: Git con el padre aprobado, ffmpeg/ffprobe y Tesseract. El modelo
de lengua 'eng' solo se usa como OCR latino, no para traducir el título.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess as sp
import tempfile

ROOT = Path(__file__).resolve().parents[3]
BASE = "f70bd61358164bc3cb25a8ac48bc4db23378cc62"
VIDEO = "game/assets/video/intro-diego-tuti.ogv"
RES = ROOT / "docs/pruebas/prologo-faroles-v4/copia"
EXPECTED = {"name":"Tuti", "title":"SUPER DIEGO", "subtitle":"y los faroles de Tuti",
            "objective":"Rescata a Tuti", "result":"¡Rescata a Tuti!"}


def raw(args, data=None):
    return sp.check_output(args, cwd=ROOT, input=data)


def old(path):
    return raw(["git", "show", f"{BASE}:{path}"])


def pcm(path):
    return raw(["ffmpeg","-v","error","-i",str(path),"-vn","-ac","2","-ar","48000",
                "-f","s16le","pipe:1"])


def ocr(path, sec, *, detail=False):
    crop = "crop=374:31:133:76,scale=1496:124" if detail else "crop=374:76:133:34,scale=1122:228"
    pic = raw(["ffmpeg","-v","error","-ss",str(sec),"-i",str(path),"-frames:v","1","-vf",crop,
               "-f","image2pipe","-c:v","png","pipe:1"])
    text = raw(["tesseract","stdin","stdout","--psm","7" if detail else "6"], pic).decode("utf-8").strip()
    return " ".join(re.sub(r"[^\w\s]|_"," ",text).split())


def video_contract(path):
    data = json.loads(raw(["ffprobe","-v","error","-count_frames","-select_streams","v:0",
        "-show_entries","stream=width,height,r_frame_rate,duration,nb_read_frames","-of","json",str(path)]))
    stream = data["streams"][0]
    assert (stream["width"],stream["height"],stream["r_frame_rate"],int(stream["nb_read_frames"])) == (640,360,"24/1",816)
    assert abs(float(stream["duration"])-34.0)<.001
    for sec in [32.10,32.60,33.05]:
        result = ocr(path,sec)
        assert f"{EXPECTED['title']} {EXPECTED['subtitle']}" in result, (path,sec,result)
        assert "abuela" not in result.casefold()
        print(f"{path.name} {sec:.2f}s OCR: {result}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--movie",type=Path,default=ROOT/VIDEO,help="OGV del juego o extraído del paquete")
    parser.add_argument("--review",type=Path,default=RES/"intro-diego-tuti.mp4")
    args = parser.parse_args()
    copy = ROOT/"game/features/story/tuti_copy.json"
    assert json.loads(copy.read_text("utf-8")) == EXPECTED, "Copia no canónica"
    # Las únicas apariciones admitidas en texto distribuido del juego son
    # ID y comparación de igualdad de ese ID en el plan de Pantano.
    occurrences = []
    for p in (ROOT/"game").rglob("*"):
        if p.suffix not in {".gd",".tscn",".tres",".json",".csv",".po"}:
            continue
        for n,line in enumerate(p.read_text(encoding="utf-8").splitlines(),1):
            if "abuela" not in line.casefold():
                continue
            assert p.name == "swamp_expansion_v4.gd" and "vivero-abuela" in line
            assert "abuela" not in line.replace("vivero-abuela","").casefold()
            occurrences.append(f"{p.relative_to(ROOT)}:{n}")
    assert len(occurrences)==2, occurrences
    print("Copia antigua: únicamente las dos apariciones del ID técnico de Pantano")
    # Ocho voces y todas las músicas del juego son los mismos archivos del padre.
    expected_paths = raw(["git","ls-tree","-r","--name-only",BASE,"game/assets/audio/story","game/assets/audio/music"]).decode().splitlines()
    checked=0
    for p in expected_paths:
        if p.endswith(".ogg"):
            assert old(p)==(ROOT/p).read_bytes(), f"Audio modificado involuntariamente: {p}"
            checked+=1
    print(f"{checked} pistas OGG idénticas a la candidata aprobada")
    assert len([p for p in expected_paths if p.startswith("game/assets/audio/story/") and p.endswith(".ogg")])==8
    video_contract(args.movie)
    video_contract(args.review)
    with tempfile.TemporaryDirectory() as d:
        before = Path(d)/"antes.ogv"
        before.write_bytes(old(VIDEO))
        legacy = ocr(before,32.6,detail=True)
        assert "ABUELA TUTI" in legacy.upper(), legacy
        audio_before=pcm(before)
        audio_after=pcm(args.movie)
        assert audio_before==audio_after,"La mezcla de la película ha cambiado"
        print(f"PCM idéntico ({len(audio_after)} bytes) SHA256 {hashlib.sha256(audio_after).hexdigest()}")
    print("COPIA Y PELÍCULA V4: correcto")


if __name__ == "__main__":
    main()
