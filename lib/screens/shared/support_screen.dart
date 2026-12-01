// lib/screens/shared/support_screen.dart
// Contact support: a WhatsApp-style chat with the Hisab team.
// Messages are saved on the phone instantly (also offline) and delivered when
// online; the team answers from the Hisab Admin app / admin website.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../services/support_service.dart';
import '../../utils/app_state.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

class SupportScreen extends StatefulWidget {
  /// Opened from Account Status: topic and a ready-made message pre-filled
  final String? initialCategory;
  final String? initialMessage;
  const SupportScreen({super.key, this.initialCategory, this.initialMessage});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const _categories = [
    ('question', Icons.help_outline_rounded),
    ('problem', Icons.bug_report_outlined),
    ('payment', Icons.payments_outlined),
    ('suggestion', Icons.lightbulb_outline_rounded),
  ];

  final _msgCtrl = TextEditingController();
  final _scroll = ScrollController();
  String _category = 'question';
  UserModel? _user;
  List<ChatMessage> _messages = [];
  bool _loaded = false;
  StreamSubscription? _userSub, _msgSub;

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null) _category = widget.initialCategory!;
    if (widget.initialMessage != null) _msgCtrl.text = widget.initialMessage!;
    _userSub = FirebaseService.getUserStream(FirebaseService.currentUserId!)
        .listen((u) { if (mounted && u != null) setState(() => _user = u); });
    _msgSub = SupportService.messages().listen((list) {
      if (!mounted) return;
      final hadAdmin = _messages.where((m) => m.fromAdmin).length;
      setState(() { _messages = list; _loaded = true; });
      // Seeing the chat counts as reading the team's replies
      if (list.where((m) => m.fromAdmin).length != hadAdmin || hadAdmin == 0) {
        SupportService.markRead();
      }
      _scrollToEnd();
    }, onError: (_) { if (mounted) setState(() => _loaded = true); });
    SupportService.markRead();
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _msgSub?.cancel();
    _msgCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  void _send() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    SupportService.send(
      user: _user, text: text, category: _category,
      lang: context.read<LangProvider>().lang,
    );
    _msgCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const CircleAvatar(
            radius: 16, backgroundColor: Colors.white24,
            child: Icon(Icons.support_agent_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(lang.t('support_team'), style: const TextStyle(fontSize: 16)),
            Text(lang.t('contact_support'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Colors.white70)),
          ])),
        ]),
      ),
      body: ReadableWidth(maxWidth: 720, child: Column(children: [
        Expanded(
          child: !_loaded
              ? const Center(child: CircularProgressIndicator())
              : _messages.isEmpty
                  ? _Intro(lang: lang)
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) => _Bubble(
                        message: _messages[i], lang: lang,
                        showDay: i == 0 || !_sameDay(_messages[i - 1].createdAt, _messages[i].createdAt),
                      ),
                    ),
        ),
        // ── Composer: topic + message ──
        Container(
          decoration: BoxDecoration(
            color: cs.surface,
            border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4))),
          ),
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final (key, icon) in _categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(icon, size: 16,
                          color: _category == key ? Colors.white : AppTheme.primary),
                      label: Text(lang.t('support_cat_$key')),
                      selected: _category == key,
                      showCheckmark: false,
                      selectedColor: AppTheme.primary,
                      labelStyle: TextStyle(
                          fontSize: 12,
                          color: _category == key ? Colors.white : cs.onSurface,
                          fontWeight: FontWeight.w600),
                      onSelected: (_) => setState(() => _category = key),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: TextField(
                  controller: _msgCtrl,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: lang.t('support_msg_hint'),
                    counterText: '',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: cs.outlineVariant)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 48, height: 48,
                child: IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: AppTheme.primary),
                  onPressed: _send,
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                  tooltip: lang.t('support_send'),
                ),
              ),
            ]),
          ]),
        ),
      ])),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _Intro extends StatelessWidget {
  final LangProvider lang;
  const _Intro({required this.lang});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: const Icon(Icons.support_agent_rounded, color: AppTheme.primary, size: 38),
          ),
          const SizedBox(height: 16),
          Text(lang.t('support_title'), textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cs.onSurface)),
          const SizedBox(height: 6),
          Text(lang.t('support_sub'), textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final LangProvider lang;
  final bool showDay;
  const _Bubble({required this.message, required this.lang, required this.showDay});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mine = !message.fromAdmin;
    final bg = mine ? AppTheme.primary : cs.surface;
    final fg = mine ? Colors.white : cs.onSurface;
    final meta = mine ? Colors.white70 : cs.onSurfaceVariant;

    return Column(children: [
      if (showDay)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10)),
            child: Text(DateFormat('d MMM yyyy').format(message.createdAt),
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ),
        ),
      Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 3),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16), topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(mine ? 16 : 4),
                bottomRight: Radius.circular(mine ? 4 : 16),
              ),
              border: mine ? null : Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!mine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(lang.t('support_team'), style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primary)),
                ),
              if (mine && message.category.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(lang.t('support_cat_${message.category}'),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white70)),
                ),
              Text(message.text, style: TextStyle(fontSize: 15, color: fg, height: 1.3)),
              const SizedBox(height: 2),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Text(DateFormat('HH:mm').format(message.createdAt),
                    style: TextStyle(fontSize: 10, color: meta)),
                if (mine) ...[
                  const SizedBox(width: 4),
                  // ⏱ waiting for internet · ✓ delivered
                  Icon(message.pending ? Icons.schedule_rounded : Icons.done_rounded, size: 13, color: meta),
                ],
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}
