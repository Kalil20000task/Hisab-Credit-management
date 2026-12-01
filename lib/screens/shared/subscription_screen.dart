// lib/screens/shared/subscription_screen.dart
// Account status. Payment is arranged outside the app; the admin activates the
// account from hsab-admin and this screen updates by itself.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/app_config_service.dart';
import '../../services/firebase_service.dart';
import '../../utils/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/app_theme.dart';
import 'support_screen.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  UserModel? _user;
  StreamSubscription? _userSub;
  AccessState? _lastState;

  @override
  void initState() {
    super.initState();
    _userSub = FirebaseService.getUserStream(FirebaseService.currentUserId!).listen((u) {
      if (!mounted || u == null) return;
      final state = u.accessState(context.read<AppConfigProvider>().trialDays);
      // Activated while this screen is open → celebrate
      if (_lastState == AccessState.expired && state == AccessState.active) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('🎉 ${context.read<LangProvider>().t('activation_success')}'),
          backgroundColor: AppTheme.accent,
        ));
      }
      setState(() { _user = u; _lastState = state; });
    });
  }

  @override
  void dispose() {
    _userSub?.cancel();
    super.dispose();
  }

  void _copyId(LangProvider lang) {
    if (_user == null) return;
    Clipboard.setData(ClipboardData(text: _user!.shortId));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(lang.t('copied')), duration: const Duration(seconds: 1)));
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final trialDays = context.watch<AppConfigProvider>().trialDays;
    final cs = Theme.of(context).colorScheme;
    final u = _user;

    return Scaffold(
      appBar: AppBar(title: Text(lang.t('activation_title'))),
      body: ReadableWidth(child: u == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : ListView(padding: const EdgeInsets.all(20), children: [
              _StatusCard(user: u, trialDays: trialDays, lang: lang),
              const SizedBox(height: 20),

              if (u.accessState(trialDays) != AccessState.active) ...[
                // Premium interest → straight to support, topic + message pre-filled
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.workspace_premium_rounded, color: AppTheme.primary, size: 28),
                      const SizedBox(width: 10),
                      Expanded(child: Text(lang.t('premium_title'),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface))),
                    ]),
                    const SizedBox(height: 8),
                    Text(lang.t('premium_sub'),
                        style: TextStyle(fontSize: 14, height: 1.45, color: cs.onSurface)),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => SupportScreen(
                            initialCategory: 'payment',
                            initialMessage: lang.t('premium_message'),
                          ))),
                        icon: const Icon(Icons.chat_bubble_outline_rounded),
                        label: Text(lang.t('premium_contact')),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                Text(lang.t('activation_info'),
                    style: TextStyle(fontSize: 13, height: 1.5, color: cs.onSurfaceVariant)),
                const SizedBox(height: 20),
              ],

              // Account ID — lets the admin identify the account
              InkWell(
                onTap: () => _copyId(lang),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.outlineVariant)),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(lang.t('account_id'), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                      const SizedBox(height: 2),
                      Text(u.shortId, style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 2,
                          fontFamily: 'monospace', color: AppTheme.primary)),
                      if (u.email.isNotEmpty)
                        Text(u.email, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    ])),
                    Icon(Icons.copy_rounded, color: cs.onSurfaceVariant),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Icon(Icons.autorenew_rounded, size: 16, color: cs.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(child: Text(lang.t('activation_auto_update'),
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
              ]),
            ])),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final UserModel user;
  final int trialDays;
  final LangProvider lang;
  const _StatusCard({required this.user, required this.trialDays, required this.lang});

  @override
  Widget build(BuildContext context) {
    final state = user.accessState(trialDays);
    final until = DateFormat('d MMM yyyy').format(user.accessUntil(trialDays));
    final days = user.daysLeft(trialDays);
    final (color, icon, title, sub) = switch (state) {
      AccessState.expired => (AppTheme.danger, Icons.lock_clock_rounded,
          lang.t('access_expired_title'), lang.t('access_expired_sub')),
      AccessState.trial => (AppTheme.warning, Icons.card_giftcard_rounded,
          (days == 1 ? lang.t('trial_day_left_one') : lang.t('trial_days_left').replaceAll('{n}', '$days')),
          '${lang.t('trial_ends_on')} $until'),
      AccessState.active => (AppTheme.accent, Icons.verified_rounded,
          lang.t('access_active_title'), '${lang.t('access_active_until')} $until'),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35))),
      child: Row(children: [
        Icon(icon, color: color, size: 36),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(sub, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface)),
        ])),
      ]),
    );
  }
}
