import 'dart:async';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../api.dart';
import '../ui.dart';
import 'discord_ui.dart';
import 'ticket_msg.dart';
import '../i18n.dart';
import '../nieve.dart';

/// Tickets: lista, chat de cada ticket y abrir uno nuevo.
class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});
  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  Key k = UniqueKey();
  List<Map<String, dynamic>> categories = [];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Tickets', style: TextStyle(fontWeight: FontWeight.w800)),
    ),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: C.pink,
      foregroundColor: Colors.white,
      onPressed: () async {
        final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => NewTicketScreen(categories: categories)));
        if (ok == true) setState(() => k = UniqueKey());
      },
      icon: const Icon(LucideIcons.plus),
      label: const Text('Nuevo ticket'),
    ),
    body: Loader<Map<String, dynamic>>(
      key: k,
      load: () => Api.i.get('/tickets'),
      builder: (context, d, reload) {
        categories = (d['categories'] as List? ?? []).cast<Map<String, dynamic>>();
        final list = (d['tickets'] as List? ?? []).cast<Map<String, dynamic>>();
        if (list.isEmpty) {
          return ListView(
            children: const [
              SizedBox(height: 120),
              Icon(LucideIcons.headset, size: 56, color: C.muted),
              SizedBox(height: 12),
              Text(
                'No tienes tickets',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  '¿Necesitas ayuda? Abre uno y el equipo de Cinammon te contesta aquí mismo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: C.muted),
                ),
              ),
            ],
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final t = list[i];
            final last = t['last'] as Map<String, dynamic>?;
            return Box(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TicketChat(id: t['id'] as int, subject: '${t['subject']}'),
                  ),
                );
                reload();
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '#${t['id']} · ${t['subject']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      _state('${t['status']}'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    last == null ? '${t['category_label'] ?? ''}' : '${last['mine'] == true ? 'Tú' : last['author']}: ${(last['text'] as String).isEmpty ? '(imagen)' : last['text']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: C.muted),
                  ),
                  const SizedBox(height: 4),
                  Text(ago(t['updated_at'] as String?), style: const TextStyle(color: C.muted, fontSize: 12)),
                ],
              ),
            );
          },
        );
      },
    ),
  );
}

Widget _state(String s) {
  final (label, color) = switch (s) {
    'open' => ('Abierto', C.green),
    'answered' => ('Respondido', C.cyan),
    'pending' => ('Pendiente', C.amber),
    'closed' => ('Cerrado', C.muted),
    _ => (s, C.muted),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
    child: Text(
      label,
      style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
    ),
  );
}

class NewTicketScreen extends StatefulWidget {
  const NewTicketScreen({super.key, required this.categories});
  final List<Map<String, dynamic>> categories;
  @override
  State<NewTicketScreen> createState() => _NewTicketScreenState();
}

class _NewTicketScreenState extends State<NewTicketScreen> {
  final subject = TextEditingController();
  final message = TextEditingController();
  String? cat;
  bool busy = false;

  Future<void> send() async {
    if (subject.text.trim().isEmpty || message.text.trim().isEmpty) {
      toast(context, 'Escribe el asunto y qué te pasa.');
      return;
    }
    setState(() => busy = true);
    try {
      await Api.i.post('/tickets', {'subject': subject.text.trim(), 'message': message.text.trim(), if (cat != null) 'category': cat});
      if (mounted) {
        toast(context, 'Ticket abierto. Te avisaremos cuando te respondan.');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nuevo ticket')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('¿De qué va?', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in widget.categories)
              ChoiceChip(label: Text('${c['label']}'), selected: cat == c['key'], selectedColor: C.pink.withValues(alpha: .25), onSelected: (_) => setState(() => cat = '${c['key']}')),
          ],
        ),
        if (cat != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('${widget.categories.firstWhere((c) => c['key'] == cat)['hint'] ?? ''}', style: const TextStyle(color: C.muted, fontSize: 13)),
          ),
        const SizedBox(height: 16),
        TextField(
          controller: subject,
          maxLength: 255,
          decoration: InputDecoration(labelText: tr('Asunto')),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: message,
          minLines: 5,
          maxLines: 12,
          maxLength: 4000,
          decoration: InputDecoration(labelText: tr('Cuéntanos qué pasa'), alignLabelWithHint: true),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy ? null : send,
          child: busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : const Text('Abrir ticket'),
        ),
      ],
    ),
  );
}

class TicketChat extends StatefulWidget {
  const TicketChat({super.key, required this.id, required this.subject, this.staff = false});
  final int id;
  final String subject;

  /// Vista del equipo (Gestión → Tickets): responde como staff y puede cambiar el estado.
  final bool staff;
  @override
  State<TicketChat> createState() => _TicketChatState();
}

class _TicketChatState extends State<TicketChat> {
  final text = TextEditingController();
  final scroll = ScrollController();
  List<Map<String, dynamic>> msgs = [];
  Map<String, dynamic>? ticket;
  TicketLook? look; // lo de Discord, como en la web de tickets (2026-12-17)
  final images = <File>[];
  bool sending = false;
  String? error;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    load();
    timer = Timer.periodic(const Duration(seconds: 15), (_) => load());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final j = await Api.i.get('${widget.staff ? '/admin' : ''}/tickets/${widget.id}');
      if (!mounted) return;
      final before = msgs.length;
      setState(() {
        ticket = j['ticket'] as Map<String, dynamic>;
        msgs = (j['messages'] as List).cast<Map<String, dynamic>>();
        look = j['discord'] is Map ? TicketLook(dm(j['discord'])) : null;
        error = null;
      });
      if (msgs.length != before) _bottom();
    } catch (e) {
      if (mounted && ticket == null) setState(() => error = '$e');
    }
  }

  /// Conversación como en la web de tickets: mensajes y avisos del bot por orden de hora.
  List<Widget> _rich() {
    final lk = look!;
    final items = <(DateTime, Widget)>[];
    DateTime at(String? s) => DateTime.tryParse(s ?? '')?.toLocal() ?? DateTime(2000);
    final first = '${ticket!['message'] ?? ''}';
    if (first.isNotEmpty) {
      items.add((
        at(ticket!['created_at'] as String?),
        TicketMessage(look: lk, dc: lk.owner, name: '${ticket!['user'] ?? 'Cliente'}', text: first, at: ticket!['created_at'] as String?),
      ));
    }
    for (final m in msgs) {
      final team = m.containsKey('client') ? m['client'] != true : m['mine'] != true;
      items.add((
        at(m['at'] as String?),
        TicketMessage(
          look: lk,
          dc: m['dc'] is Map ? dm(m['dc']) : null,
          name: '${m['author']}',
          avatar: m['avatar'] as String?,
          text: '${m['text']}',
          images: (m['images'] as List).cast<String>(),
          at: m['at'] as String?,
          team: team,
          reactions: dl(m['reactions']),
          gifs: dl(m['gifs']),
        ),
      ));
    }
    for (final b in lk.botMessages) {
      items.add((
        at(b['at'] as String?),
        TicketMessage(
          look: lk,
          dc: lk.botProfile,
          name: 'Cinammon',
          bot: true,
          text: '${b['text'] ?? ''}',
          images: (b['images'] as List? ?? const []).cast<String>(),
          at: b['at'] as String?,
          links: dl(b['links']),
          reactions: dl(b['reactions']),
        ),
      ));
    }
    items.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final i in items) i.$2];
  }

  void _bottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  });

  Future<void> pick() async {
    final files = await ImagePicker().pickMultiImage(imageQuality: 85, limit: 6);
    setState(() => images.addAll(files.map((f) => File(f.path)).take(6 - images.length)));
  }

  Future<void> send() async {
    if (text.text.trim().isEmpty && images.isEmpty) return;
    setState(() => sending = true);
    try {
      await Api.i.reply(widget.id, text.text.trim(), images, prefix: widget.staff ? '/admin' : '');
      text.clear();
      images.clear();
      await load();
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> _status(String st) async {
    if (st == 'closed') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('¿Cerrar el ticket?'),
          content: const Text('Se guarda el transcript y se avisa al cliente, igual que desde la web.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cerrar')),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await Api.i.post('/admin/tickets/${widget.id}/status', {'status': st});
      if (mounted)
        toast(context, switch (st) {
          'open' => 'Ticket abierto.',
          'pending' => 'Esperando al cliente.',
          _ => 'Ticket cerrado.',
        });
      await load();
    } catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final closed = ticket?['status'] == 'closed';
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            Text(
              'Ticket #${widget.id}${ticket != null ? ' · ${ticket!['category_label']}' : ''}${widget.staff && ticket?['user'] != null ? ' · ${ticket!['user']}' : ''}',
              style: const TextStyle(color: C.muted, fontSize: 12),
            ),
          ],
        ),
        actions: [
          if (widget.staff && ticket != null)
            PopupMenuButton<String>(
              tooltip: tr('Estado del ticket'),
              icon: const Icon(LucideIcons.ellipsisVertical),
              onSelected: _status,
              itemBuilder: (_) => [
                if (ticket!['status'] != 'open') const PopupMenuItem(value: 'open', child: Text('Marcar como abierto')),
                if (ticket!['status'] != 'pending') const PopupMenuItem(value: 'pending', child: Text('Esperando al cliente')),
                if (ticket!['status'] != 'closed') const PopupMenuItem(value: 'closed', child: Text('Cerrar ticket')),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: error != null
                ? Center(
                    child: Text(error!, style: const TextStyle(color: C.muted)),
                  )
                : ticket == null
                ? const Center(child: Cargando())
                : ListView(
                    controller: scroll,
                    padding: const EdgeInsets.all(14),
                    children: look != null ? _rich() : [
                      if ((ticket!['message'] ?? '') != '')
                        ChatBubble(
                          mine: !widget.staff,
                          author: widget.staff ? '${ticket!['user'] ?? 'Cliente'}' : 'Tú',
                          text: '${ticket!['message']}',
                          images: const [],
                          at: ticket!['created_at'] as String?,
                        ),
                      for (final m in msgs)
                        ChatBubble(
                          mine: m['mine'] == true,
                          author: '${m['author']}',
                          avatar: m['avatar'] as String?,
                          text: '${m['text']}',
                          images: (m['images'] as List).cast<String>(),
                          at: m['at'] as String?,
                        ),
                    ],
                  ),
          ),
          if (closed)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              color: C.card,
              child: Text(
                widget.staff ? 'Ticket cerrado. Puedes reabrirlo desde el menú de arriba.' : 'Este ticket está cerrado. Si necesitas algo más, abre uno nuevo.',
                textAlign: TextAlign.center,
                style: TextStyle(color: C.muted),
              ),
            )
          else
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                decoration: const BoxDecoration(
                  color: C.bar,
                  border: Border(top: BorderSide(color: C.line)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (images.isNotEmpty)
                      SizedBox(
                        height: 70,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final f in images)
                              Padding(
                                padding: const EdgeInsets.all(4),
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.file(f, width: 62, height: 62, fit: BoxFit.cover),
                                    ),
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      child: GestureDetector(
                                        onTap: () => setState(() => images.remove(f)),
                                        child: const CircleAvatar(radius: 10, backgroundColor: Colors.black87, child: Icon(LucideIcons.x, size: 13)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: sending ? null : pick,
                          icon: const Icon(LucideIcons.image, color: C.muted),
                        ),
                        Expanded(
                          child: TextField(
                            controller: text,
                            minLines: 1,
                            maxLines: 5,
                            decoration: InputDecoration(hintText: tr('Escribe un mensaje…'), contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: C.pink),
                          onPressed: sending ? null : send,
                          icon: sending
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(LucideIcons.send, color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.mine, required this.author, this.avatar, required this.text, required this.images, this.at});
  final bool mine;
  final String author;
  final String? avatar;
  final String text;
  final List<String> images;
  final String? at;

  @override
  Widget build(BuildContext context) {
    final bubble = Flexible(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine ? C.pink.withValues(alpha: .22) : C.card,
          border: Border.all(color: mine ? C.pink.withValues(alpha: .4) : C.line),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              author,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: mine ? C.pink : C.cyan),
            ),
            if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: SelectableText(text)),
            for (final u in images)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: GestureDetector(
                  onTap: () => openUrl(context, u),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(u, fit: BoxFit.cover),
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Text(ago(at), style: const TextStyle(color: C.muted, fontSize: 11)),
          ],
        ),
      ),
    );
    return Row(
      mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: mine
          ? [const SizedBox(width: 48), bubble]
          : [
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 6),
                child: Avatar(url: avatar, name: author, size: 30),
              ),
              bubble,
              const SizedBox(width: 48),
            ],
    );
  }
}
