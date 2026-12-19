import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import '../api.dart';
import '../i18n.dart';
import '../season.dart';
import '../ui.dart';

/// País e idioma en Inicio (1.8.5). Se guardan en la cuenta: son los mismos que en las webs y en el bot.
class PaisIdioma extends StatelessWidget {
  const PaisIdioma({super.key, required this.locale, required this.reload});
  final Map<String, dynamic> locale;
  final Future<void> Function() reload;

  Future<void> _elige(BuildContext context, bool pais) async {
    final Map<String, dynamic> d;
    try {
      d = await Api.i.get('/idioma');
    } on ApiError catch (e) {
      if (context.mounted) toast(context, e.message);
      return;
    } catch (_) {
      if (context.mounted) toast(context, 'Sin conexión. Revisa internet y prueba otra vez.');
      return;
    }
    if (!context.mounted) return;
    final ahora = pais ? d['country'] : (d['lang'] ?? 'es');
    final v = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      builder: (_) => _Lista(
        titulo: pais ? 'Tu país' : 'Idioma',
        nota: pais ? 'Cambia los colores de la temporada, las fiestas y la moneda y la hora de las webs.' : 'Se cambia en la app, en las webs, en los correos y en lo que te dice el bot por privado.',
        items: ((pais ? d['countries'] : d['langs']) as List).cast<Map<String, dynamic>>(),
        ahora: '$ahora',
      ),
    );
    if (v == null || v == ahora || !context.mounted) return;
    try {
      await Api.i.post('/idioma', {pais ? 'country' : 'lang': v});
      if (pais) {
        await (await SharedPreferences.getInstance()).setString('pais', v);
        await Season.i.refresh();
      } else {
        await I18n.i.fijos((d['fijos'] as List? ?? []).cast<String>());
        await I18n.i.cambia(v);
      }
      await reload();
    } on ApiError catch (e) {
      if (context.mounted) toast(context, e.message);
    } catch (_) {
      if (context.mounted) toast(context, 'Sin conexión. Revisa internet y prueba otra vez.');
    }
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: _Boton(icon: LucideIcons.mapPin, titulo: 'País', valor: '${locale['country_name'] ?? 'Elegir'}', onTap: () => _elige(context, true))),
      const SizedBox(width: 8),
      Expanded(child: _Boton(icon: LucideIcons.languages, titulo: 'Idioma', valor: '${locale['lang_name'] ?? 'Español'}', onTap: () => _elige(context, false))),
    ],
  );
}

class _Boton extends StatelessWidget {
  const _Boton({required this.icon, required this.titulo, required this.valor, required this.onTap});
  final IconData icon;
  final String titulo, valor;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Box(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, size: 18, color: C.pink),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: const TextStyle(color: C.muted, fontSize: 12)),
              Text(valor, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            ],
          ),
        ),
        const Icon(LucideIcons.chevronDown, size: 16, color: C.muted),
      ],
    ),
  );
}

class _Lista extends StatefulWidget {
  const _Lista({required this.titulo, required this.nota, required this.items, required this.ahora});
  final String titulo, nota, ahora;
  final List<Map<String, dynamic>> items;
  @override
  State<_Lista> createState() => _ListaState();
}

class _ListaState extends State<_Lista> {
  String q = '';
  static String _n(String s) {
    const a = 'áàäâãéèëêíìïîóòöôõúùüûñç', b = 'aaaaaeeeeiiiiooooouuuunc';
    return s.toLowerCase().split('').map((c) => a.contains(c) ? b[a.indexOf(c)] : c).join();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.items.where((x) => _n('${x['name']} ${x['es'] ?? ''}').contains(_n(q)) || '${x['code']}'.toLowerCase() == q.toLowerCase()).toList()
      ..sort((a, b) => (a['code'] == widget.ahora ? 0 : 1) - (b['code'] == widget.ahora ? 0 : 1));
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .75,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(widget.titulo, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                    const SizedBox(height: 4),
                    Text(widget.nota, style: const TextStyle(color: C.muted, fontSize: 13)),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (s) => setState(() => q = s.trim()),
                      decoration: InputDecoration(hintText: tr('Buscar'), prefixIcon: const Icon(LucideIcons.search, size: 18), isDense: true),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: l.length,
                  itemBuilder: (_, i) {
                    final si = l[i]['code'] == widget.ahora;
                    return ListTile(
                      title: Text('${l[i]['name']}', style: TextStyle(fontWeight: si ? FontWeight.w800 : FontWeight.w500)),
                      trailing: si ? Icon(LucideIcons.check, color: C.pink, size: 20) : ((l[i]['currency'] ?? l[i]['es']) != null ? Text('${l[i]['currency'] ?? l[i]['es']}', style: const TextStyle(color: C.muted, fontSize: 12)) : null),
                      onTap: () => Navigator.pop(context, '${l[i]['code']}'),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
