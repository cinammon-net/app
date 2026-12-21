import 'dart:async';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../i18n.dart';
import '../ui.dart';
import 'discord_ui.dart';
import 'ticket_msg.dart';
import '../nieve.dart';

/// Comentarios de una sugerencia o de un fallo tuyo (1.8.5, «que en las sugerencias y eso se pueda escribir en ellas»):
/// el mismo hilo de Discord, leído y escrito desde la app. [ruta]: '/sugerencias/19' o '/ayuda/fallos/14'.
class ComentariosScreen extends StatefulWidget {
  const ComentariosScreen({super.key, required this.ruta, required this.kicker, required this.titulo, required this.texto, this.nota, this.thread});
  final String ruta, kicker, titulo, texto;
  final String? nota, thread;
  @override
  State<ComentariosScreen> createState() => _ComentariosScreenState();
}

class _ComentariosScreenState extends State<ComentariosScreen> {
  static final _look = TicketLook(null);
  final text = TextEditingController();
  final scroll = ScrollController();
  final images = <File>[];
  List<Map<String, dynamic>> msgs = [];
  bool cargado = false, falla = false, sending = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    timer?.cancel();
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool bajar = false}) async {
    try {
      final j = await Api.i.get('${widget.ruta}/comentarios');
      if (!mounted) return;
      setState(() {
        falla = j['ok'] != true;
        if (!falla) msgs = (j['messages'] as List? ?? []).cast<Map<String, dynamic>>();
        cargado = true;
      });
      if (bajar) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        });
      }
    } catch (_) {
      if (mounted && !cargado) setState(() => cargado = falla = true);
    }
  }

  Future<void> _pick() async {
    final fs = await ImagePicker().pickMultiImage(imageQuality: 85, maxWidth: 2000, limit: 3);
    if (mounted) setState(() => images.addAll(fs.map((f) => File(f.path)).take(3 - images.length)));
  }

  Future<void> _send() async {
    if (text.text.trim().isEmpty && images.isEmpty) return;
    setState(() => sending = true);
    try {
      await Api.i.multipart('${widget.ruta}/comentarios', {'message': text.text.trim()}, fileField: 'images[]', files: images);
      text.clear();
      images.clear();
      await _load(bajar: true);
    } on ApiError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, 'Sin conexión. Revisa internet y prueba otra vez.');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.kicker, style: const TextStyle(fontWeight: FontWeight.w800)),
      actions: [
        if ((widget.thread ?? '') != '')
          IconButton(
            tooltip: tr('Ver en Discord'),
            onPressed: () => openUrl(context, 'https://discord.com/channels/1190032384096206909/${widget.thread}', external: true),
            icon: const Icon(LucideIcons.externalLink, size: 20),
          ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                Text(widget.titulo, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 8),
                Box(padding: const EdgeInsets.all(14), child: SelectableText(widget.texto, style: const TextStyle(fontSize: 14, height: 1.4))),
                if ((widget.nota ?? '') != '') ...[
                  const SizedBox(height: 12),
                  Text('Respuesta del equipo', style: TextStyle(color: C.pink, fontSize: 12.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(widget.nota!, style: const TextStyle(fontSize: 13.5, height: 1.4)),
                ],
                const SectionTitle('Comentarios'),
                if (!cargado)
                  const Padding(padding: EdgeInsets.all(16), child: Center(child: Cargando()))
                else if (falla && msgs.isEmpty)
                  const Text('Ahora mismo no se pueden cargar los comentarios.', style: TextStyle(color: C.muted))
                else if (msgs.isEmpty)
                  const Text('Todavía no hay comentarios. Escribe el primero.', style: TextStyle(color: C.muted)),
                for (final m in msgs)
                  TicketMessage(
                    look: _look,
                    dc: m['dc'] is Map ? dm(m['dc']) : null,
                    name: '${m['author']}',
                    avatar: m['avatar'] as String?,
                    text: '${m['text'] ?? ''}',
                    images: (m['images'] as List? ?? []).cast<String>(),
                    at: m['at'] as String?,
                    team: m['team'] == true,
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: C.bar,
              border: Border(top: BorderSide(color: C.line)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (images.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final f in images)
                        InputChip(
                          avatar: ClipRRect(borderRadius: BorderRadius.circular(6), child: Image.file(f, width: 24, height: 24, fit: BoxFit.cover)),
                          label: const Text('Imagen'),
                          onDeleted: () => setState(() => images.remove(f)),
                        ),
                    ],
                  ),
                Row(
                  children: [
                    IconButton(tooltip: tr('Añadir imagen'), onPressed: sending || images.length >= 3 ? null : _pick, icon: const Icon(LucideIcons.image, color: C.muted)),
                    Expanded(
                      child: TextField(
                        controller: text,
                        minLines: 1,
                        maxLines: 5,
                        maxLength: 1500,
                        buildCounter: (_, {required currentLength, required isFocused, required maxLength}) => null,
                        decoration: InputDecoration(hintText: tr('Escribe un comentario…'), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      tooltip: tr('Enviar'),
                      style: IconButton.styleFrom(backgroundColor: C.pink),
                      onPressed: sending ? null : _send,
                      icon: sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(LucideIcons.send, color: Colors.white),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(10, 4, 10, 0),
                  child: Text('Sale con tu nombre y también se ve en el hilo de Discord.', style: TextStyle(color: C.muted, fontSize: 11.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
