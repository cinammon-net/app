import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:open_filex/open_filex.dart';

import 'api.dart';
import 'ui.dart';
import 'i18n.dart';

/// Versión de esta app. Al subirla en pubspec.yaml hay que cambiarla aquí también (la comprueba test/version_test.dart).
const appVersion = '1.8.7';

/// En Linux, si va como AppImage se actualiza con el AppImage; si se instaló con el .deb, con el .deb.
bool get _appImage => Platform.isLinux && (Platform.environment['APPIMAGE'] ?? '').isNotEmpty;

String get _platform => Platform.isMacOS ? 'mac' : Platform.isWindows ? 'windows' : Platform.isLinux ? (_appImage ? 'linux-appimage' : 'linux') : Platform.isAndroid ? 'android' : 'ios';

bool _newer(String a, String b) {
  final x = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final y = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  for (var i = 0; i < 3; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p > q;
  }
  return false;
}

/// Si hay una versión más nueva publicada: {version, url}. Si no, o si falla, null.
Future<Map<String, String>?> checkUpdate() async {
  if (Platform.isIOS) return null; // en iPhone se actualiza desde la tienda
  try {
    final j = await Api.i.get('/version?platform=$_platform');
    final v = j['version'] as String?;
    if (v != null && _newer(v, appVersion)) return {'version': v, 'url': '${j['url']}', if (j['file'] != null) 'file': '${j['file']}'};
  } catch (_) {}
  return null;
}

/// Se actualiza sola (1.1.1, «¿no se puede actualizar sola sin descargar?»): descarga la versión nueva con
/// su barra de progreso y la instala. Windows: instalador en silencio y se vuelve a abrir. Mac: cambia la app
/// en su sitio y la abre. Linux AppImage: cambia el archivo. Android: abre el instalador del sistema (pide «Instalar»).
/// Si algo falla, abre la descarga en el navegador como antes.
Future<void> installUpdate(BuildContext context, Map<String, String> up) async {
  final file = up['file'];
  final auto = file != null && (Platform.isWindows || Platform.isMacOS || Platform.isAndroid || Platform.isLinux);
  if (!auto) {
    await openUrl(context, up['url']!, external: true);
    return;
  }
  final progress = ValueNotifier<double?>(null);
  final estado = ValueNotifier<String>('Descargando la versión ${up['version']}…');
  var cancel = false;
  unawaited(showDialog(
    context: context,
    barrierDismissible: false,
    builder: (c) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Row(children: [Icon(LucideIcons.download, color: C.pink), const SizedBox(width: 10), const Text('Actualizando')]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          ValueListenableBuilder(valueListenable: estado, builder: (_, s, _) => Text(s)),
          const SizedBox(height: 14),
          ValueListenableBuilder(
            valueListenable: progress,
            builder: (_, p, _) => Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: p, minHeight: 8, color: C.pink, backgroundColor: C.line)),
              const SizedBox(height: 4),
              Text(p == null ? '' : '${(p * 100).round()} %', style: const TextStyle(color: C.muted, fontSize: 12)),
            ]),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              cancel = true;
              Navigator.pop(c);
            },
            child: const Text('Cancelar'),
          ),
        ],
      ),
    ),
  ));

  void cerrar() {
    if (context.mounted && !cancel) Navigator.of(context, rootNavigator: true).pop();
  }

  try {
    final name = Uri.parse(file).pathSegments.last;
    final dir = await Directory.systemTemp.createTemp('cinammon-update');
    final out = File('${dir.path}/$name');
    final res = await http.Client().send(http.Request('GET', Uri.parse(file)));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final total = res.contentLength ?? 0;
    var got = 0;
    final sink = out.openWrite();
    await for (final chunk in res.stream) {
      if (cancel) {
        await sink.close();
        return;
      }
      sink.add(chunk);
      got += chunk.length;
      if (total > 0) progress.value = got / total;
    }
    await sink.close();
    if (cancel) return;
    progress.value = null;
    estado.value = Platform.isAndroid ? 'Listo. Toca «Instalar» en la ventana de Android.' : 'Instalando… la app se cerrará y se volverá a abrir sola.';

    if (Platform.isAndroid) {
      final r = await OpenFilex.open(out.path, type: 'application/vnd.android.package-archive');
      cerrar();
      if (r.type != ResultType.done && context.mounted) {
        toast(context, 'Android no ha dejado abrir el instalador: permite «Instalar apps desconocidas» para Cinammon en Ajustes.');
      }
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (Platform.isWindows) {
      await Process.start(out.path, ['/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CLOSEAPPLICATIONS'], mode: ProcessStartMode.detached);
      exit(0);
    }
    if (Platform.isMacOS) {
      // .../Cinammon.app/Contents/MacOS/Cinammon → .../Cinammon.app
      final app = File(Platform.resolvedExecutable).parent.parent.parent.path;
      final script = '''
sleep 1
MNT=\$(mktemp -d)
hdiutil attach -nobrowse -quiet -mountpoint "\$MNT" "${out.path}" || exit 1
NEW=\$(ls -d "\$MNT"/*.app | head -1)
rm -rf "$app.old" && mv "$app" "$app.old" && cp -R "\$NEW" "$app" && rm -rf "$app.old" || { rm -rf "$app"; mv "$app.old" "$app"; }
hdiutil detach -quiet "\$MNT"
xattr -dr com.apple.quarantine "$app" 2>/dev/null
open "$app"
''';
      await Process.start('/bin/sh', ['-c', script], mode: ProcessStartMode.detached);
      exit(0);
    }
    if (Platform.isLinux) {
      if (_appImage) {
        final dest = Platform.environment['APPIMAGE']!;
        final tmp = '$dest.nuevo';
        await out.copy(tmp);
        await Process.run('chmod', ['+x', tmp]);
        await File(tmp).rename(dest);
        await Process.start(dest, [], mode: ProcessStartMode.detached);
        exit(0);
      }
      // Instalada con el .deb: se abre con el instalador de programas del sistema (pide la contraseña)
      await Process.start('xdg-open', [out.path], mode: ProcessStartMode.detached);
      cerrar();
      return;
    }
  } catch (_) {
    cerrar();
    if (context.mounted) {
      toast(context, 'No se ha podido actualizar sola. Te abro la descarga.');
      await openUrl(context, up['url']!, external: true);
    }
  }
}
