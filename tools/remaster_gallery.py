#!/usr/bin/env python3
"""Empaqueta las comparativas de Godot. Las imágenes se copian sin recodificarlas."""

import argparse
import csv
import json
import re
import shutil
import tempfile
from html import escape
from pathlib import Path
from string import Template

GAME = Path(__file__).resolve().parents[1] / "game"
REVISIONS = ("base", "propuesta")
LABELS = ("Antes", "Después")
POINTS = {
    "inicio": "Inicio del recorrido", "tercio": "Primer tercio", "mitad": "Mitad",
    "ultimo": "Último tercio", "meta": "Antes de la meta", "mecanismo": "Mecanismo o primera llave",
    "especial": "Zona especial o tercera llave", "entrada": "Entrada en la arena",
    "espera": "Espera", "aviso": "Aviso del guardián", "ataque": "Ejecución del ataque",
    "apertura": "Ventana de vulnerabilidad", "impacto": "Reacción al impacto",
    "fase2": "Segunda fase", "fase3": "Tercera fase", "retirada": "Derrota y retirada",
}


def captures(source):
    """No emparejar capturas por orden si se ha perdido un punto de cámara."""
    before, after = ({p.name for p in (source / rev).glob("*.webp")} for rev in REVISIONS)
    if before != after:
        raise ValueError(f"Tomas sin pareja en {source}: {sorted(before ^ after)}")
    # La primera pasada no incluía la espera. Si aparece, exigirla en los ocho mundos.
    waiting = any(name.endswith("-espera.webp") for name in before)
    catalog = (GAME / "features/world_map/world_catalog.gd").read_text(encoding="utf-8")
    worlds = dict(re.findall(r'"id": "(world_\d+)", "name": "([^"]+)"', catalog))
    stages = ("level_01", "level_02", "level_03", "boss")
    for number in range(1, 9):
        world = f"world_{number:02}"
        for index, stage in enumerate(stages, 1):
            data = (GAME / "data/worlds" / world / f"{stage}.tres").read_text(encoding="utf-8")
            title = re.search(r'^subtitle = "([^"]+)"', data, re.MULTILINE)[1]
            if world == "world_01" and stage == "level_01":
                title = "El despertar del bosque"  # Nombre del selector.
            if stage != "boss":
                title = f"{number}–{index} · {title}"
            names = [name for name in before if name.startswith(f"{world}_{stage}-")]
            expected = ({"entrada", "aviso", "ataque", "apertura", "impacto", "fase2", "retirada"}
                        if stage == "boss" else {"inicio", "tercio", "mitad", "ultimo", "meta", "mecanismo", "especial"})
            if stage == "boss" and number == 8:
                expected.add("fase3")
            if stage == "boss" and waiting:
                expected.add("espera")
            points = {}
            for name in names:
                match = re.fullmatch(rf"{world}_{stage}-[0-9]+[a-z]?-(\w+)\.webp", name)
                if not match or match[1] not in expected or match[1] in points:
                    raise ValueError(f"Punto no previsto o repetido: {name}")
                points[match[1]] = name
            missing = expected - points.keys()
            if missing:
                raise ValueError(f"Puntos ausentes en {world}/{stage}: {sorted(missing)}")
            for point in POINTS:
                if point not in points:
                    continue
                name = points[point]
                before.remove(name)
                yield (worlds[world], title, POINTS[point], *(source / rev / name for rev in REVISIONS))
    if before:
        raise ValueError(f"Vistas no clasificadas: {sorted(before)}")


def supplement(path):
    with path.open(encoding="utf-8-sig", newline="") as stream:
        for index, row in enumerate(csv.reader(stream, delimiter="\t"), 1):
            if not row:
                continue
            if len(row) != 4 or not all(row[i].strip() for i in (0, 1, 3)):
                raise ValueError(f"Anexo incompleto en la línea {index}")
            group, caption, old, new = row
            yield ("Anexos", group, caption, path.parent / old if old else None, path.parent / new)


def image_links(output, rows):
    items = []
    manifest = []
    for i, (world, stage, point, old, new) in enumerate(rows):
        links, paths = [], []
        title = escape(f"{world} · {stage} · {point}")
        for revision, label, src in zip(REVISIONS, LABELS, (old, new)):
            if src is None:
                paths.append("")
                continue
            if src.suffix.lower() not in (".png", ".webp", ".jpg", ".jpeg") or not src.stat().st_size:
                raise ValueError(f"Imagen no válida: {src}")
            name = f"anexo-{i:03}{src.suffix.lower()}" if world == "Anexos" else src.name
            dest = output / revision / name
            shutil.copyfile(src, dest)
            paths.append(f"{revision}/{name}")
            links.append(f'<a href="{revision}/{name}" data-side="{revision}" '
                         f'aria-label="{label} · {title}">{label}</a>')
        if world == "Anexos":
            manifest.append((stage, point, *paths))
        if old is None:
            links.insert(0, "Sin captura anterior")
        items.append(f'<li data-world="{escape(world)}" data-stage="{escape(stage)}">'
                     f'{escape(world)} · {escape(stage)} · <b>{escape(point)}</b> {" · ".join(links)}</li>')
    if manifest:
        with (output / "anexos.tsv").open("w", encoding="utf-8", newline="") as stream:
            csv.writer(stream, delimiter="\t", lineterminator="\n").writerows(manifest)
    return "\n".join(items)


def metrics(source):
    keys = ("fps_medios", "fps_min", "ms_p50", "ms_p95", "ms_max", "llamadas", "carga_ms", "memoria_motor", "texturas")
    headers = ("FPS medios", "FPS mín.", "p50 (ms)", "p95 (ms)", "Máx. (ms)", "Dibujos", "Carga (ms)", "Motor (MiB)", "Texturas (MiB)")
    logs = [source / f"{rev}-medidas.log" for rev in REVISIONS]
    if not any(path.exists() for path in logs):
        return ""
    records, devices, peaks = {}, [], []
    for label, rev, log in zip(LABELS, REVISIONS, logs):
        for line in log.read_text(encoding="utf-8").splitlines():
            if line.startswith("EQUIPO "):
                devices.append(f"{label} · {escape(line[7:])}")
            if line.startswith("MEDIDA "):
                sample = json.loads(line[7:])
                if (sample["id"], label) in records:
                    raise ValueError(f'Medición repetida para {sample["id"]} en {log}')
                records[sample["id"], label] = sample
        timing = source / f"{rev}-capturas.log"
        if timing.is_file():
            peak = re.search(r"Maximum resident set size \(kbytes\):\s*(\d+)", timing.read_text(encoding="utf-8"))
            if peak:
                peaks.append(f"{label} · {int(peak[1]) / 1024:.1f} MiB".replace(".", ","))
    rows = []
    for number in range(1, 9):
        for label in LABELS:
            if (f"world_{number:02}_level_02", label) not in records:
                raise ValueError(f"Falta la medida {number}–2 · {label}")
            record = records[f"world_{number:02}_level_02", label]
            cells = []
            for key in keys:
                value = record[key] / 1048576 if key in ("memoria_motor", "texturas") else record[key]
                cells.append(f"<td>{value:.1f}</td>".replace(".", ","))
            rows.append(f'<tr><th scope="row">{number}–2 · {label}</th>{"".join(cells)}</tr>')
    peak_text = f'<p>Pico de memoria residente al capturar (proceso aparte) · {" / ".join(peaks)}</p>' if peaks else ""
    return f"""<details id="rendimiento"><summary>Rendimiento de las ocho segundas aventuras</summary>
<p>{"<br>".join(devices)}</p>
<p>Reloj real, 10 fotogramas de calentamiento y 90 intervalos por aventura con la cámara en movimiento.
Los percentiles p50 y p95 muestran el tiempo por fotograma. El mínimo de FPS se calcula a partir
del intervalo más largo. Dibujos indica llamadas medias por cuadro.
La carga incluye la primera imagen. La memoria estática de Godot y la de texturas son contadores distintos.
La ejecución en un servidor con renderizado por software no predice el rendimiento de un móvil.</p>
<div tabindex="0" role="region" aria-label="Tabla de rendimiento, desplazable en horizontal">
<table><caption>Medidas en Godot con el renderizador Compatibility</caption>
<thead><tr><th scope="col">Aventura</th>{"".join(f'<th scope="col">{h}</th>' for h in headers)}</tr></thead>
<tbody>{"".join(rows)}</tbody></table></div>{peak_text}</details>"""


PAGE = Template("""<!doctype html>
<html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Super Diego · Galería de la remasterización 2.5D</title>
<meta name="description" content="Compara los ocho mundos, 24 aventuras y ocho guardianes de Super Diego antes y después de la remasterización gráfica 2.5D en Godot.">
<style>
*{box-sizing:border-box}
body{margin:0 auto;padding:clamp(1rem,3vw,3rem);max-width:112rem;background:#0a1927;color:#eaf4fb;font:1rem/1.5 system-ui,sans-serif}
header,nav,.pair{display:flex;align-items:center;justify-content:space-between;gap:.8rem;flex-wrap:wrap}
h1,h2,p{margin:0}h1{font-size:clamp(1.7rem,4vw,2.4rem);line-height:1.15;letter-spacing:-.03em}
h2{font-size:1.16rem;font-weight:650}p{color:#c4d5e0;margin:.6rem 0}strong,figcaption{color:#91f0ca}
a{color:#ffdc95;text-decoration-thickness:.1em;text-underline-offset:.2em}
label{font-weight:600;display:block;min-width:0}label span{display:block;margin-bottom:.3rem}
button,select{font:inherit;background:#16314a;color:inherit;padding:.6rem;border:1px solid #6e8aa1;border-radius:.55rem;min-height:2.9rem;cursor:pointer}
select{width:100%;text-overflow:ellipsis}button{padding-inline:1.1rem;font-weight:650}
button:hover,select:hover{border-color:#ffdc95}button:last-child{background:#98e9cb;color:#07281f}
:focus-visible{outline:3px solid #ffdc95;outline-offset:4px}
.skip:not(:focus){position:absolute;left:-200vw}
.filters{display:grid;grid-template-columns:1fr 1.35fr 1.1fr .85fr;gap:1rem;margin:1.5rem 0}
.pair{align-items:flex-start;margin:1rem 0}
.overlay{display:grid;grid-template-columns:100%;isolation:isolate}
.overlay figure{grid-area:1/1}
.overlay figure:last-child{text-align:right}
.overlay figure:first-child img{clip-path:inset(0 calc(100% - var(--cut,50%)) 0 0)}
.overlay figure:last-child img{clip-path:inset(0 0 0 var(--cut,50%))}
#slider{margin-top:1rem}input[type=range]{display:block;width:100%;margin:0;min-height:44px;accent-color:#91f0ca}
figure{margin:0;flex:1 1 24rem}figcaption{font-weight:700;margin-bottom:.4rem}
img{display:block;width:100%;height:auto;max-height:80vh;object-fit:contain;border-radius:.75rem}
nav div{display:flex;gap:.6rem}summary{cursor:pointer;min-height:3rem;padding:.7rem 0;font-weight:650;color:#ffdc95}
details{border-top:1px solid #446077}details div{overflow-x:auto;margin:.5rem 0}
table{width:100%;border-collapse:collapse;font-variant-numeric:tabular-nums}
th,td{text-align:right;border-bottom:1px solid #446077;padding:.55rem}
th:first-child{text-align:left;white-space:nowrap}thead{background:#16314a}tbody tr:nth-child(even){color:#91f0ca}
li{margin-block:.65rem}li a{display:inline-block;padding:.3rem}li b{margin-right:.5rem}
[hidden]{display:none}
@media(max-width:56rem){.filters{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:36rem){.filters{grid-template-columns:1fr;gap:.55rem;margin:1rem 0}nav div{width:100%}button{flex:1;padding-inline:.5rem}}
</style></head>
<body><a class="skip" href="#contenido">Saltar a la galería</a>
<header><div><strong>SUPER DIEGO · 2.5D</strong><h1>Antes y después</h1></div>
<div>$count comparativas · 24 aventuras · 8 guardianes$extra<br>Campaña 26b718f · Propuesta $revision</div></header>
<main id="contenido" tabindex="-1"><section id="viewer" hidden aria-label="Visor de capturas">
<div class="filters">
<label><span>Mundo</span><select id="world"></select></label>
<label><span>Aventura o guardián</span><select id="stage"></select></label>
<label><span>Punto de cámara</span><select id="point"></select></label>
<label><span>Vista</span><select id="mode">
<option value="both">Comparar</option><option value="overlay">Superponer</option><option value="base">Solo antes</option><option value="propuesta">Solo después</option>
</select></label></div>
<nav aria-label="Recorrer todas las tomas">
<h2><span role="status" aria-atomic="true" id="status"></span></h2>
<div><button id="prev">Anterior</button><button id="next">Siguiente</button></div></nav>
<label id="slider" hidden>Separación entre antes y después
<input id="cut" type="range" min="0" max="100" value="50" aria-controls="tomas"></label>
<div class="pair" id="tomas" tabindex="-1"></div>
<p id="originals"></p>
<p id="source"></p>
</section>
<details open id="index"><summary>Índice con enlaces a los originales</summary>
<ol>$links</ol></details>
$metrics
<details><summary>Cómo se hicieron las capturas</summary>
<p>Las parejas de la campaña proceden de puntos de cámara reproducidos en Godot a 1280 × 720.
La simulación avanza a 30 pasos por segundo. Diego se coloca en cada punto sin recorrer el trayecto.
Los estados de los guardianes se fuerzan para estudiar la silueta y los avisos.
Estas imágenes no acreditan una partida completa ni sirven para medir FPS.</p>$note</details></main>
<script>
const byId = id => document.getElementById(id);
const world = byId("world"), stage = byId("stage"), point = byId("point"), mode = byId("mode");
const cut = byId("cut"), pair = byId("tomas");
const rows = Array.from(document.querySelectorAll("#index li"), item => ({
  world:item.dataset.world, stage:item.dataset.stage, point:item.querySelector("b").textContent,
  links:item.querySelectorAll("a")
}));
function fill(menu, values, active){
  menu.replaceChildren(...Array.from(new Set(values), value => new Option(value,value,false,value === active)));
}
let current = 0;
function show(index){
  current = (index + rows.length) % rows.length;
  const row = rows[current], sameWorld = rows.filter(r => r.world === row.world);
  world.value = row.world;
  fill(stage, sameWorld.map(r => r.stage), row.stage);
  fill(point, sameWorld.filter(r => r.stage === row.stage).map(r => r.point), row.point);
  const title = [row.world, row.stage, row.point].join(" · ");
  byId("status").textContent = (current+1) + " de " + rows.length + " — " + title;
  mode.disabled = row.links.length === 1;
  const originals = byId("originals");
  originals.replaceChildren("A tamaño original · ");
  byId("source").textContent = row.world === "Anexos" ? byId("extra-source").textContent : "";
  pair.replaceChildren(...Array.from(row.links, (link, i) => {
    const figure = document.createElement("figure"), caption = document.createElement("figcaption");
    const image = new Image();
    if(i) originals.append(" · ");
    originals.append(link.cloneNode(true));
    caption.textContent = link.textContent + (mode.disabled ? " · Sin captura anterior" : "");
    image.alt = link.textContent + " · " + title;
    image.src = link.getAttribute("href");
    figure.append(caption, image);
    return figure;
  }));
  setMode();
}
function setMode(){
  const overlay = !mode.disabled && mode.value === "overlay";
  pair.classList.toggle("overlay", overlay);
  byId("slider").hidden = !overlay;
  for (const [i, figure] of Array.from(pair.children).entries()){
    figure.hidden = !mode.disabled && !overlay && mode.value !== "both" && rows[current].links[i].dataset.side !== mode.value;
  }
}
cut.oninput = () => {
  pair.style.setProperty("--cut", cut.value + "%");
  cut.setAttribute("aria-valuetext", cut.value + "% antes y " + (100-cut.value) + "% después");
};
cut.oninput();
fill(world, rows.map(r => r.world), rows[0].world);
world.onchange = () => show(rows.findIndex(r => r.world === world.value));
stage.onchange = () => show(rows.findIndex(r => r.world === world.value && r.stage === stage.value));
point.onchange = () => show(rows.findIndex(r => r.world === world.value && r.stage === stage.value && r.point === point.value));
byId("prev").onclick = () => show(current-1);
byId("next").onclick = () => show(current+1);
mode.onchange = setMode;
show(0);
byId("viewer").hidden = false;
byId("index").open = false;
</script></body></html>
""")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Carpeta del artefacto comparativa-visual")
    parser.add_argument("output", type=Path, help="Carpeta nueva para la galería")
    parser.add_argument("--revision", required=True, help="SHA de la propuesta del flujo visual")
    parser.add_argument("--extra", type=Path, help="Anexo TSV con grupo, título, original y propuesta")
    parser.add_argument("--extra-base", default="Actions 308 · 43195c0", help="Referencia anterior de los anexos")
    args = parser.parse_args()
    if args.output.exists() or not re.fullmatch(r"[a-fA-F0-9]{7,40}", args.revision):
        parser.error("Indica un directorio nuevo y un SHA de 7 a 40 dígitos hexadecimales")
    try:
        rows = list(captures(args.source))
        count = len(rows)
        if args.extra:
            rows.extend(supplement(args.extra))
        more = len(rows) - count
        if len(set(r[:3] for r in rows)) != len(rows):
            raise ValueError("Hay títulos duplicados en el mismo grupo")
        with tempfile.TemporaryDirectory(dir=args.output.parent) as temp:
            path = Path(temp) / "gallery"
            for rev in REVISIONS:
                (path / rev).mkdir(parents=True)
            html = PAGE.substitute(
                links=image_links(path, rows), metrics=metrics(args.source), count=count,
                revision=args.revision, extra=f" · {more} anexos" if more else "",
                note=(f'<p id="extra-source">Base de los anexos · {escape(args.extra_base)}. '
                      'Cada prueba conserva su resolución original.</p>'
                      '<p><a href="anexos.tsv" download>Descargar el índice de anexos en TSV</a></p>' if more else ""),
            )
            (path / "index.html").write_text(html, encoding="utf-8")
            path.rename(args.output)
    except (OSError, ValueError, KeyError) as error:
        parser.error(str(error))
    print(f"{args.output / 'index.html'} · {count} comparativas y {more} anexos")


if __name__ == "__main__":
    main()
