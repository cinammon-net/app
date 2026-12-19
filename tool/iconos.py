#!/usr/bin/env python3
"""Monta los iconos de temporada (1.8.2) a partir de la C ya recoloreada: python3 tool/iconos.py <carpeta con las C> <carpeta del panel>
Los del ordenador van al panel (se descargan); los del móvil, dentro de la app, porque Android y iPhone no dejan otra cosa."""
import glob, json, os, sys
from PIL import Image, ImageDraw
src, panel = sys.argv[1:3]
app = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOVIL = ['autumn', 'winter', 'spring', 'summer', 'christmas', 'halloween', 'black_friday', 'miami', 'new_years_eve', 'new_year', 'reyes', 'valentine', 'carnival', 'easter']
BASE = 'winter'  # el que lleva la app recién instalada: cambiarlo con la temporada al sacar versión
FONDO = '#0C0814'

def cuadro(fg, n):
    """C sobre fondo oscuro, a sangre."""
    k = int(n * 1.35)
    g = fg.resize((k, k), Image.LANCZOS)
    o = Image.new('RGBA', (n, n), FONDO)
    d = (k - n) // 2
    o.alpha_composite(g.crop((d, d, d + n, d + n)))
    return o

def redondo(fg, n, margen=.0):
    """Con esquinas redondas; el Mac deja además un margen alrededor."""
    q = cuadro(fg, 1024)
    m = Image.new('L', (1024, 1024), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, 1023, 1023), 230, fill=255)
    q.putalpha(m)
    t = round(n * (1 - 2 * margen))
    o = Image.new('RGBA', (n, n))
    o.paste(q.resize((t, t), Image.LANCZOS), ((n - t) // 2,) * 2)
    return o

def guarda(im, p):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    im.save(p, optimize=True)

for f in sorted(glob.glob(src + '/*.png')):
    k = os.path.basename(f)[:-4]
    fg = Image.open(f).convert('RGBA')
    guarda(redondo(fg, 256), f'{panel}/{k}.png')
    guarda(redondo(fg, 512, .1), f'{panel}/{k}-mac.png')
    if k in MOVIL:
        res = f'{app}/android/app/src/main/res'
        guarda(fg.resize((432, 432), Image.LANCZOS), f'{res}/drawable-xxxhdpi/ic_c_{k}.png')
        guarda(redondo(fg, 144), f'{res}/mipmap-xxhdpi/ic_l_{k}.png')
        with open(f'{res}/mipmap-anydpi-v26/ic_l_{k}.xml', 'w') as h:
            h.write(f'<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n  <background android:drawable="@color/ic_launcher_background"/>\n  <foreground>\n      <inset android:drawable="@drawable/ic_c_{k}" android:inset="16%" />\n  </foreground>\n</adaptive-icon>\n')
        if k != BASE:  # el de fábrica es AppIcon
            d = f'{app}/ios/Runner/Assets.xcassets/Icono-{k}.appiconset'
            guarda(cuadro(fg, 1024).convert('RGB').quantize(255), f'{d}/icono.png')
            json.dump({'images': [{'filename': 'icono.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'}], 'info': {'author': 'xcode', 'version': 1}}, open(f'{d}/Contents.json', 'w'), indent=2)
    if k == BASE:
        guarda(cuadro(fg, 1024).convert('RGB'), f'{app}/assets/icon/app-icon.png')
        guarda(redondo(fg, 1024, .1), f'{app}/assets/icon/app-icon-mac.png')
        guarda(fg.resize((1024, 1024), Image.LANCZOS), f'{app}/assets/icon/app-icon-fg.png')
