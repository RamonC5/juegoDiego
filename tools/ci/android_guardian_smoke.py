"""Install the produced ARM64 APK on CI's disposable emulator and really enter Nudor."""
from pathlib import Path
import argparse
import re
import time
import test_android_apk as device

XY = r'([0-9.]+),([0-9.]+)'
TITLE = re.compile('SUPER_DIEGO_ENTRANCE_READY play='+XY)
GUARDIAN = re.compile('SUPER_DIEGO_GUARDIAN_CARD world=world_01 center='+XY)
TIER = re.compile('SUPER_DIEGO_GUARDIAN_TIER world=world_01 tier=1 center='+XY)
ARENA = re.compile('SUPER_DIEGO_GUARDIAN_READY level=world_01_boss tier=1 max=3(?=\\s|$)')
TOUCH = re.compile('SUPER_DIEGO_(?:PAD left=|TOUCH mode=)')
JUMP = re.compile('SUPER_DIEGO_JUMP in_air=')


def wait(marker, label):
    return device.await_screen(marker,label,timeout=90)[0]


def tap_transition(source, target, label, name):
    """Use live normalized coordinates. Retry after removing Android OS overlays, not game state."""
    for attempt in range(1,4):
        if target.search(device.logs()): return
        device.dismiss_fullscreen_hint()
        time.sleep(.65)
        coord=wait(source,label)
        if target.search(device.logs()): return
        w,h=device.screenshot(f'{name}-{attempt}.png')
        device.tap_coordinates(coord,w,h)
        try:
            device.await_screen(target,label,timeout=28)
            return
        except RuntimeError:
            # Very slow translated GLES can delay loading. Capture rather than invent a hit.
            print(f'No apareció {label} tras intento {attempt}; revisando ventana actual.',flush=True)
    wait(target,label)


def main():
    parser=argparse.ArgumentParser(description=__doc__); parser.add_argument('apk',type=Path); parser.add_argument('output',type=Path); a=parser.parse_args()
    qemu = [device.adb('shell','getprop',key).stdout.strip() for key in ('ro.boot.qemu','ro.kernel.qemu')]
    if b'1' not in qemu: raise RuntimeError('QA only on the disposable emulator')
    device.OUTPUT=a.output.resolve(); device.OUTPUT.mkdir(parents=True,exist_ok=True)
    package=device.PACKAGE
    # The AOSP first-use immersive overlay covered the real map in run #498.
    # Pre-acknowledge only inside the disposable CI emulator. Some versions
    # render a transient dialog anyway: dismiss again after each real screen.
    confirmation=device.adb('shell','settings','put','secure','immersive_mode_confirmations','confirmed',check=False)
    after=device.adb('shell','settings','get','secure','immersive_mode_confirmations',check=False).stdout.strip()
    print('Confirmación de modo inmersivo del emulador:',confirmation.returncode,after.decode('utf-8','replace'),flush=True)
    result=device.adb('install','-r',str(a.apk))
    if b'Success' not in result.stdout: raise RuntimeError('APK installation not confirmed')
    device.adb('logcat','-c')
    device.adb('shell','monkey','-p',package,'-c','android.intent.category.LAUNCHER','1')
    try:
        wait(re.compile(device.FILM_READY.pattern+'|'+TITLE.pattern),'la película o portada')
        if not TITLE.search(device.logs()): tap_transition(device.FILM_READY,TITLE,'portada después de película','carga')
        tap_transition(TITLE,device.MAP_READY,'el mapa real','portada')
        # La voz nueva y el Mundo 0 se comprueban en el mismo APK instalado,
        # sin perfiles precargados ni navegar por estados de prueba falsos.
        device.dismiss_fullscreen_hint()
        w,h=device.screenshot('mapa-prologo.png')
        device.play_prologue_from_map('prologo-v3',w,h)
        device.dismiss_fullscreen_hint()
        tap_transition(device.MAP_READY,GUARDIAN,'el selector de Bosque','mapa')
        tap_transition(GUARDIAN,TIER,'los tres grados reales','bosque')
        tap_transition(TIER,ARENA,'Nudor, grado 1, tres segmentos','grados')
        device.await_screen(TOUCH,'los mandos reales de la arena',timeout=90,after_latest=ARENA)
        device.dismiss_fullscreen_hint(); w,h=device.screenshot('nudor.png')
        old=len(JUMP.findall(device.logs()))
        for _ in range(5):
            time.sleep(.7); current=device.logs()
            jump_button=list(device.GESTURE_PATTERN.finditer(current))
            if jump_button: device.tap_coordinates(jump_button[-1],w,h)
            elif device.PAD_PATTERN.search(current):
                p=device.visible_pad(current,w,h)['jump']; device.adb('shell','input','tap',str(p[0]),str(p[1]))
            else: device.adb('shell','input','keyevent','62')
            time.sleep(.6)
            if len(JUMP.findall(device.logs()))>old: break
        device.await_screen(JUMP,'un salto físico de Diego',old,timeout=30,after_latest=ARENA)
        device.screenshot('nudor-salto.png')
        if not device.adb('shell','pidof',package).stdout.strip(): raise RuntimeError('Application closed')
        print('ANDROID NATIVO: APK instalado, portada → prólogo (voz y primer farol) → mapa → Bosque → Nudor grado 1 / 3 segmentos; mandos y salto.')
    finally:
        record=device.logs(); (device.OUTPUT/'logcat.txt').write_text(record,encoding='utf-8')
        # Conservar también el estado exacto que dejó una interacción fallida.
        try: device.screenshot('pantalla-final.png')
        except RuntimeError as err: print(f'No se obtuvo pantalla final: {err}',flush=True)
        if re.search(r'(?:FATAL EXCEPTION|SCRIPT ERROR):',record): raise RuntimeError('Android/GDScript reported an error')

if __name__=='__main__': main()
