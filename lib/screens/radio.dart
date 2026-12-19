import 'dart:async';
import 'dart:convert';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../i18n.dart';
import '../ui.dart';
import 'bots_otros.dart' show Volumen;
import 'discord_ui.dart';
import 'bots.dart' show fmt;

typedef Emisora = ({String key, String name, String cc});

const _sinTilde = {'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e', 'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i', 'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u', 'ñ': 'n', 'ç': 'c'};
String llano(String s) => s.toLowerCase().split('').map((c) => _sinTilde[c] ?? c).join().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Busca en todos los países, primero las del elegido y las que empiezan por lo escrito (como radio.cinammon.net).
List<Emisora> buscaEmisoras(List<Emisora> todas, Map<String, String> paises, String texto, String cc) {
  final q = llano(texto);
  if (q.isEmpty) return todas.where((e) => e.cc == cc).toList();
  final w = q.split(' ');
  final l = todas.where((e) {
    final n = llano(e.name), p = llano(paises[e.cc] ?? '');
    return w.every((x) => n.contains(x) || p.contains(x));
  }).toList();
  int v(bool b) => b ? 0 : 1;
  l.sort((a, b) {
    var r = v(a.cc == cc) - v(b.cc == cc);
    if (r == 0) r = v(llano(a.name).startsWith(q)) - v(llano(b.name).startsWith(q));
    return r != 0 ? r : a.name.length - b.name.length;
  });
  return l;
}

/// Radio 24/7 (1.8.9, radio.cinammon.net): qué emisora suena en el Discord de Cinammon y cambiarla por otra.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});
  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  Map<String, dynamic>? d;
  List<Emisora> todas = [];
  Map<String, String> paises = {};
  final q = TextEditingController();
  String? cc, error, poniendo;
  bool sinLista = false;
  int ver = 40;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    load();
    _lista();
    timer = Timer.periodic(const Duration(seconds: 10), (_) => load());
  }

  @override
  void dispose() {
    timer?.cancel();
    q.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final r = await Api.i.get('/bot/musica');
      if (mounted) {
        setState(() {
          d = r;
          error = null;
        });
      }
    } catch (e) {
      if (mounted && d == null) setState(() => error = '$e');
    }
  }

  Future<void> _lista() async {
    try {
      final p = await SharedPreferences.getInstance();
      final r = await Api.client.get(Uri.parse('https://panel.cinammon.net/radios-mundo.json')).timeout(const Duration(seconds: 15));
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final l = <Emisora>[], n = <String, String>{};
      for (final c in j['countries'] as List) {
        n['${c[0]}'] = '${c[1]}';
        for (final e in c[2] as List) {
          l.add((key: '${e[0]}', name: '${e[1]}', cc: '${c[0]}'));
        }
      }
      if (mounted) {
        setState(() {
          todas = l;
          paises = n;
          cc = p.getString('radio_pais');
          sinLista = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => sinLista = true);
    }
  }

  Future<void> act(Map<String, dynamic> body, {bool quiet = false}) async {
    if (poniendo != null) return;
    setState(() => poniendo = '${body['emisora'] ?? ''}');
    try {
      final r = await Api.i.post('/bot/musica', body);
      if (!mounted) return;
      if (r['error'] != null) {
        toast(context, '${r['error']}');
      } else if (!quiet) {
        toast(context, r['ok'] is String ? '${r['ok']}' : 'Hecho.');
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => poniendo = null);
      await load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final x = d;
    return Scaffold(
      appBar: AppBar(title: const Text('Radio')),
      body: x == null
          ? Center(child: error == null ? CircularProgressIndicator(color: C.pink) : Text(error!, style: const TextStyle(color: C.muted)))
          : RefreshIndicator(color: C.pink, onRefresh: load, child: _body(x)),
    );
  }

  Widget _body(Map<String, dynamic> d) {
    final bot = dm(d['radioBot']), me = dm(d['me']), canal = dm(d['radioChannel']);
    final voz = me['voice'] == null ? null : dm(me['voice']);
    final s = dl(d['sessions']).where((s) => s['radio'] != null).fold<Map<String, dynamic>?>(null, (a, b) => a == null || dm(b['guild'])['main'] == true ? b : a);
    final rd = s == null ? null : dm(s['radio']);
    final dentro = s != null && voz != null && voz['channel'] == dm(s['channel'])['id'];
    final actual = rd?['key'] as String?;
    final mio = paises.containsKey(d['myCc']) ? '${d['myCc']}' : 'ES';
    final pais = paises.containsKey(cc) ? cc! : mio;
    final l = buscaEmisoras(todas, paises, q.text, pais);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        Box(
          color: C.tint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Avatar(url: bot['avatar'] as String?, name: '${bot['name'] ?? 'Cinammon Radio'}', size: 60),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d['online'] != true ? 'Sin conexión' : 'Radio 24/7', style: TextStyle(color: C.pink, fontSize: 12.5, fontWeight: FontWeight.w800)),
                    Text(rd == null ? 'La radio no suena ahora mismo' : '${rd['name']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                    Text(
                      rd == null ? 'Vuelve sola en un momento.' : (rd['sleeping'] == true ? 'En pausa hasta que entre alguien al canal.' : (rd['live'] != null ? 'Ahora: ${rd['live']}' : 'Sonando en directo.')),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: C.muted, fontSize: 13),
                    ),
                    if (s != null) Text('${fmt(s['listeners'])} escuchando', style: const TextStyle(color: C.muted, fontSize: 12.5)),
                  ]),
                ),
              ]),
              if (dentro) ...[
                const SizedBox(height: 8),
                Volumen(value: ((s['volume'] as num?) ?? 80).toDouble(), onEnd: (v) => act({'accion': 'volumen', 'nivel': v.round()}, quiet: true)),
              ] else ...[
                const SizedBox(height: 12),
                Text(
                  dm(d['user'])['discord'] == false ? 'Vincula tu Discord en Cuenta para cambiar la emisora.' : 'Suena en el canal de radio del Discord de Cinammon. Para escucharla o cambiarla, entra en ese canal.',
                  style: const TextStyle(fontSize: 13.5, height: 1.4),
                ),
                if (canal['id'] != null) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => openUrl(context, 'https://discord.com/channels/${canal['guild']}/${canal['id']}', external: true),
                    icon: const Icon(LucideIcons.headphones, size: 18),
                    label: const Text('Entrar en el canal'),
                  ),
                ],
              ],
            ],
          ),
        ),
        const SectionTitle('Para cualquier momento'),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final e in dl(d['stations'])) _chip('${e['key']}', '${e['name']}', actual)]),
        const SectionTitle('Emisoras del mundo'),
        if (todas.isEmpty)
          sinLista
              ? Row(children: [const Expanded(child: Text('No se han podido cargar las emisoras.', style: TextStyle(color: C.muted))), TextButton(onPressed: _lista, child: const Text('Reintentar'))])
              : Center(child: CircularProgressIndicator(color: C.pink))
        else ...[
          Text('${fmt(todas.length)} emisoras de ${paises.length} países', style: const TextStyle(color: C.muted, fontSize: 12.5)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey(pais),
            initialValue: pais,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('País'), isDense: true),
            items: [
              for (final c in [mio, ...paises.keys.where((c) => c != mio)]) DropdownMenuItem(value: c, child: Text(c == mio ? '${paises[c]} (tu país)' : '${paises[c]}', overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) async {
              setState(() {
                cc = v;
                q.clear();
                ver = 40;
              });
              if (v != null) await (await SharedPreferences.getInstance()).setString('radio_pais', v);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: q,
            onChanged: (_) => setState(() => ver = 40),
            decoration: InputDecoration(hintText: tr('Busca cualquier emisora'), prefixIcon: const Icon(LucideIcons.search, size: 18)),
          ),
          const SizedBox(height: 12),
          if (l.isEmpty) const Text('No encuentro ninguna con ese nombre.', style: TextStyle(color: C.muted)),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final e in l.take(ver)) _chip(e.key, e.cc == pais ? e.name : '${e.name} · ${paises[e.cc]}', actual)]),
          if (l.length > ver) TextButton(onPressed: () => setState(() => ver += 80), child: Text('Ver más (${l.length - ver})')),
        ],
      ],
    );
  }

  Widget _chip(String key, String name, String? actual) => ChoiceChip(
    avatar: poniendo == key && key.isNotEmpty ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : null,
    label: Text(name),
    selected: key == actual,
    onSelected: key == actual ? (_) {} : (_) => act({'accion': 'radio', 'emisora': key}),
  );
}
