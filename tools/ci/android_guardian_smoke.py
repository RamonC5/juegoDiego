"""Install the produced ARM64 APK on CI's disposable emulator and really enter Nudor."""
from pathlib import Path
import argparse
import re
import time
import test_android_apk as device

XY = r'([0-9.]+),([0-9.]+)'
TITLE = re.compile('SUPER_DIEGO_ENTRANCE_READY play='+XY)
SECOND = re.compile('SUPER_DIEGO_RHYTHM_CARD level=world_01_level_02 center='+XY)
THIRD = re.compile('SUPER_DIEGO_RHYTHM_CARD level=world_01_level_03 center='+XY)
TOUCH = re.compile('SUPER_DIEGO_(?:PAD left=|TOUCH mode=)')
JUMP = re.compile('SUPER_DIEGO_JUMP in_air=')


def main():
    parser=argparse.ArgumentParser(description=__doc__); parser.add_argument('apk',type=Path); parser.add_argument('output',type=Path); a=parser.parse_args()
    qemu = [device.adb('shell','getprop',key).stdout.strip() for key in ('ro.boot.qemu','ro.kernel.qemu')]
    if b'1' not in qemu: raise RuntimeError('QA only on the disposable emulator')
    device.OUTPUT=a.output.resolve(); device.OUTPUT.mkdir(parents=True,exist_ok=True)
    package=device.PACKAGE
    result=device.adb('install','-r',str(a.apk))
    if b'Success' not in result.stdout: raise RuntimeError('APK installation not confirmed')
    device.adb('logcat','-c')
    device.adb('shell','monkey','-p',package,'-c','android.intent.category.LAUNCHER','1')
    try:
        # The loading movie can finish on a slow emulator before the first ADB poll.
        def wait(marker,title): return device.await_screen(marker,title,timeout=90)[0]
        device.dismiss_fullscreen_hint()
        wait(re.compile(device.FILM_READY.pattern+'|'+TITLE.pattern),'la película o portada')
        if not TITLE.search(device.logs()):
            w,h=device.screenshot('carga.png'); device.tap_coordinates(wait(device.FILM_READY,'la película'),w,h)
        title=wait(TITLE,'la portada V3'); w,h=device.screenshot('portada.png'); device.tap_coordinates(title,w,h)
        island=wait(device.MAP_READY,'el mapa real'); device.tap_coordinates(island,w,h)
        col=wait(SECOND,'la segunda columna del selector'); row=wait(THIRD,'la segunda fila del selector')
        # Position of the fourth card in the live 2×2 grid, not a fixed ADB coordinate.
        x=float(col[1]); y=float(row[2])
        if not .01<x<.99 or not .01<y<.99: raise RuntimeError('Fourth card off-screen')
        device.adb('shell','input','tap',str(round(w*x)),str(round(h*y)))
        time.sleep(1.0); device.screenshot('grados.png')
        # The picker explicitly focuses GuardianTier1; the actual Android enter key accepts it.
        old=len(TOUCH.findall(device.logs())); device.adb('shell','input','keyevent','66')
        device.await_screen(TOUCH,'los mandos de la arena después de elegir Aprender',old,timeout=90)
        device.screenshot('nudor.png')
        # Wait for the hero to reach the ground. Prefer the actual touch control
        # printed by the game and retry across a possible initial cutscene.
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
        device.await_screen(JUMP,'un salto físico de Diego',old,timeout=30)
        device.screenshot('nudor-salto.png')
        if not device.adb('shell','pidof',package).stdout.strip(): raise RuntimeError('Application closed')
        print('ANDROID NATIVO: APK instalado, portada → Bosque → guardián → primera aventura, mandos y salto.')
    finally:
        record=device.logs(); (device.OUTPUT/'logcat.txt').write_text(record,encoding='utf-8')
        if re.search(r'(?:FATAL EXCEPTION|SCRIPT ERROR):',record): raise RuntimeError('Android/GDScript reported an error')

if __name__=='__main__': main()
