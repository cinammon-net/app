#!/usr/bin/env python3
"""Pasarlo SIEMPRE después de `dart run flutter_launcher_icons`: esa herramienta pone ic_launcher en todos los icon del manifiesto."""
import os, re
p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'android/app/src/main/AndroidManifest.xml')
s = open(p).read()
s, n = re.subn(r'(Icono_([a-z_]+)"(?:(?!</?activity-alias).)*?android:icon=")@mipmap/\w+', r'\1@mipmap/ic_l_\2', s, flags=re.S)
open(p, 'w').write(s)
print(n, 'iconos')

# iPhone: la herramienta también pisa la lista de iconos alternativos (y el ajuste de símbolos de Swift)
p = os.path.join(os.path.dirname(p), '../../../../ios/Runner.xcodeproj/project.pbxproj')
fabrica = re.search(r'Icono_([a-z_]+)"\s+android:enabled="true"', s) or re.search(r'Icono_([a-z_]+)"(?:(?!</?activity-alias).)*?android:enabled="true"', s, re.S)
claves = [k for k in re.findall(r'Icono_([a-z_]+)"', s) if k != fabrica[1]]
x = open(p).read()
x = re.sub(r'\n\s*ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = [^;]*;', '', x)
x = x.replace('ASSET_SYMBOL_EXTENSIONS = AppIcon;', 'ASSET_SYMBOL_EXTENSIONS = YES;')
x, n = re.subn(r'(\n\s*)(ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;)', lambda m: m[1] + 'ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = "' + ' '.join('Icono-' + k for k in claves) + '";' + m[1] + m[2], x)
open(p, 'w').write(x)
print(n, 'configuraciones de iPhone,', len(claves), 'alternativos; de fábrica', fabrica[1])
