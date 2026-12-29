"""Static guarantee: only manual dispatch or an explicit art-branch marker runs the gameplay battery."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
MANUAL = "github.event_name == 'workflow_dispatch' && inputs.full_validation"
ART_OPT_IN = "github.event_name == 'push' && github.ref_name == 'codex/remaster-arte-ocho-mundos' && contains(github.event.head_commit.message, '[full-ci]')"
FULL = f"(({MANUAL}) || ({ART_OPT_IN}))"
FAST = {
    "Obtener el repositorio", "Preparar los directorios temporales", "Preparar Java 17",
    "Preparar las herramientas Android", "Descargar y comprobar Godot",
    "Instalar las plantillas Android de la misma versión", "Recuperar la firma de pruebas",
    "Preparar la firma de pruebas y la exportación", "Importar recursos necesarios para compilar",
    "Exportar el APK instalable", "Verificar que los recursos obligatorios están empaquetados",
    "Comprobar la firma y el paquete Android", "Guardar el APK para descargar",
    "Comprobar el arranque básico del juego empaquetado",
    "Mostrar la descarga y las instrucciones", "Conservar los registros si falla la compilación",
}
def main():
    s = (ROOT / ".github/workflows/validate.yml").read_text(encoding="utf-8")
    top, jobs = s.split("\njobs:\n", 1)
    assert "\n  push:\n" in top and "\n  pull_request:" not in top
    assert re.search(r"full_validation:\n\s+description: .+\n\s+type: boolean\n\s+default: true",top)
    assert "&& '-validation' || ''" in top
    build, windows = jobs.split("\n  windows-biomas:", 1)
    assert FULL in windows.split("runs-on:",1)[0], "Windows no puede arrancar con push"
    steps = re.split(r"(?m)^      - name: ", build)[1:]
    names=set()
    manual=0
    for step in steps:
        name=step.split("\n",1)[0]
        names.add(name)
        condition=re.search(r"(?m)^        if: (.+)$",step)
        expression=condition.group(1) if condition else ""
        if name in FAST:
            assert MANUAL not in expression and ART_OPT_IN not in expression, f"APK rápido pierde {name}"
            assert "--script tools/tests/" not in step and "test_android_apk.py" not in step, f"Prueba de juego en {name}"
            if name == "Comprobar el arranque básico del juego empaquetado":
                # Solo el smoke de carga del paquete ya exportado. No incluye partidas
                # completas, suites de gameplay ni el emulador.
                assert "--main-pack" in step and "test_packaged_level_boot.gd" in step
                assert step.count("--script") == 1
        elif name == "Resultado íntegro de la revisión de arte":
            assert "always()" in expression and ART_OPT_IN in expression
            assert 'v.get("outcome")' in step and "sys.exit(int(bool(failed or cancelled or absent)))" in step
        else:
            assert FULL in expression, f"Prueba no solicitada explícitamente: {name}"
            if "continue-on-error: true" not in step:
                assert "continue-on-error:" in step and ART_OPT_IN in step and "id: art_check_" in step, name
            manual+=1
    assert FAST <= names and manual>=50
    assert "Instalar y jugar el APK ARM64 en Android" in names
    print(f"MODOS CI: {len(FAST)} pasos de construcción/integridad, {manual} pasos de validación explícita, Windows explícito.")
if __name__=="__main__":
    main()
