#!/usr/bin/env python3
"""Pasarlo SIEMPRE después de `dart run flutter_launcher_icons`: esa herramienta pone ic_launcher en todos los icon del manifiesto."""
import os, re
p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'android/app/src/main/AndroidManifest.xml')
s = open(p).read()
s, n = re.subn(r'(Icono_([a-z_]+)"(?:(?!</?activity-alias).)*?android:icon=")@mipmap/\w+', r'\1@mipmap/ic_l_\2', s, flags=re.S)
open(p, 'w').write(s)
print(n, 'iconos')
