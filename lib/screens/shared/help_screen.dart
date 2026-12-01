// lib/screens/shared/help_screen.dart
// Help & FAQ: searchable questions with step-by-step guides (works offline).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/app_state.dart';
import '../../utils/app_theme.dart';
import '../../utils/faq_content.dart';
import '../../widgets/common_widgets.dart';
import 'support_screen.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    final q = _query.trim();
    final sections = faqFor(lang.lang)
        .map((s) => FaqSection(s.icon, s.title,
            q.isEmpty ? s.items : s.items.where((i) => i.matches(q)).toList()))
        .where((s) => s.items.isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(lang.t('help_faq'))),
      body: ReadableWidth(maxWidth: 720, child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: lang.t('help_search'),
            prefixIcon: const Icon(Icons.search),
            isDense: true,
          ),
        ),
        const SizedBox(height: 16),
        if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(child: Text(lang.t('help_no_results'),
                textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant))),
          ),
        for (final section in sections) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Row(children: [
              Icon(section.icon, size: 20, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(section.title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface))),
            ]),
          ),
          for (final item in section.items) _FaqTile(item: item, expanded: q.isNotEmpty),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        // Still stuck → contact support
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            const Icon(Icons.support_agent_rounded, color: AppTheme.primary, size: 36),
            const SizedBox(height: 8),
            Text(lang.t('help_still_need'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: cs.onSurface)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const SupportScreen())),
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                label: Text(lang.t('contact_support')),
              ),
            ),
          ]),
        ),
      ])),
    );
  }
}

class _FaqTile extends StatelessWidget {
  final FaqItem item;
  final bool expanded;
  const _FaqTile({required this.item, required this.expanded});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Theme(
        // no divider lines inside the tile
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey(item.q),
          initiallyExpanded: expanded,
          shape: const RoundedRectangleBorder(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: Text(item.q,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: cs.onSurface)),
          children: [
            Text(item.a, style: TextStyle(fontSize: 14, height: 1.45, color: cs.onSurface)),
            if (item.steps.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (var i = 0; i < item.steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(
                      radius: 11, backgroundColor: AppTheme.primary,
                      child: Text('${i + 1}', style: const TextStyle(
                          color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item.steps[i],
                        style: TextStyle(fontSize: 13.5, height: 1.4, color: cs.onSurface))),
                  ]),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
