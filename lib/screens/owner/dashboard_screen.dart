// lib/screens/owner/dashboard_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_state.dart';
import '../../widgets/common_widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'add_transaction_screen.dart';
import 'customer_screens.dart';
import 'settings_screen.dart';
import '../../services/reminder_service.dart';
import '../../services/local_cache_service.dart';
import '../../services/update_service.dart';
import '../../services/app_config_service.dart';
import '../shared/app_tutorial_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  int _currentTab = 0;
  UserModel? _user;
  StreamSubscription? _userSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _userSub = FirebaseService.getUserStream(FirebaseService.currentUserId!)
        .listen((user) { if (mounted) setState(() => _user = user); });
    FirebaseService.updateLastActive(FirebaseService.currentUserId!);
    _maybeShowTutorial();
    // Check for a newer version once the dashboard is showing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) UpdateService.checkForUpdate(context);
      });
    });
  }

  Future<void> _maybeShowTutorial() async {
    final shown = await LocalCacheService.isTutorialShown();
    if (shown || !mounted) return;
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    await Navigator.of(context).push(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.transparent,
      pageBuilder: (_, __, ___) => AppTutorialScreen(
        onDone: () {
          Navigator.of(context).pop();
          LocalCacheService.setTutorialShown();
        },
      ),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 400),
    ));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      FirebaseService.updateLastActive(FirebaseService.currentUserId!);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _userSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(
        index: _currentTab,
        children: [
          _HomeTab(user: _user),
          const CustomerListScreen(embedded: true),
          SettingsScreen(user: _user, onUpdate: () {}),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (i) => setState(() => _currentTab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.dashboard_outlined), selectedIcon: const Icon(Icons.dashboard), label: lang.t('dashboard') != 'dashboard' ? lang.t('dashboard') : 'Dashboard'),
          NavigationDestination(icon: const Icon(Icons.people_outline), selectedIcon: const Icon(Icons.people), label: lang.t('customers')),
          NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: lang.t('settings')),
        ],
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  final UserModel? user;
  const _HomeTab({this.user});
  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  List<CustomerModel> _customers = [];
  List<CustomerModel> _dueReminders = [];
  bool _initialLoad = true;
  bool _remindersDismissed = false;
  StreamSubscription? _customerSub;

  @override
  void initState() {
    super.initState();
    _customerSub = FirebaseService.getCustomers(FirebaseService.currentUserId!).listen((data) {
      if (mounted) setState(() {
        _customers = data;
        _initialLoad = false;
        _dueReminders = ReminderService.getDue(data);
      });
    }, onError: (_) { if (mounted) setState(() => _initialLoad = false); });
  }

  @override
  void dispose() { _customerSub?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final themeP = context.watch<ThemeProvider>();
    final cs = Theme.of(context).colorScheme;
    final fmt = NumberFormat('#,##0', 'en_US');
    final currency = widget.user?.currencySymbol ?? 'UGX';
    final trialDays = context.watch<AppConfigProvider>().trialDays;

    final totalCredit = _customers.fold<double>(0, (s, c) => s + (c.totalCredit > 0 ? c.totalCredit : 0));
    final owing = _customers.where((c) => c.totalCredit > 0).toList()
      ..sort((a, b) => b.totalCredit.compareTo(a.totalCredit));
    final cleared = _customers.where((c) => c.totalCredit <= 0).length;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showQuickCreditSheet(context),
        icon: const Icon(Icons.add),
        label: Text(lang.t('add_credit')),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => await Future.delayed(const Duration(milliseconds: 400)),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // ── Header ─────────────────────────
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${lang.t('hello')}, ${widget.user?.name.split(' ').first ?? '...'} 👋',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: cs.onBackground)),
                        Text(widget.user?.shopName ?? '',
                            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
                      ])),
                      // Controls row: Language + Theme + Subscription
                      Row(children: [
                        // Language toggle
                        GestureDetector(
                          onTap: () => _showLangPicker(context, lang),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              _kLangFlags[lang.lang] ?? '🌐',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Theme toggle
                        GestureDetector(
                          onTap: () => themeP.setMode(themeP.isDark ? ThemeMode.light : ThemeMode.dark),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              themeP.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                              size: 18, color: AppTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Access badge: trial days left / premium / expired
                        if (widget.user != null)
                          _AccessBadge(user: widget.user!, trialDays: trialDays, lang: lang),
                      ]),
                    ]),
                    // ── Trial / activation banner ──────
                    if (widget.user != null &&
                        _AccessBanner.shouldShow(widget.user!, trialDays)) ...[
                      _AccessBanner(user: widget.user!, trialDays: trialDays, lang: lang),
                      const SizedBox(height: 12),
                    ],
                    // ── Reminder Banner ────────────────
                    if (_dueReminders.isNotEmpty &&
                        !_remindersDismissed &&
                        (widget.user?.autoRemindersEnabled ?? true)) ...[
                      _ReminderBannerTile(
                        count: _dueReminders.length,
                        lang: lang,
                        onSend: () => _showReminderSheet(context),
                        onDismiss: () => setState(() => _remindersDismissed = true),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // ── Blue Summary Banner ─────────────
                    Container(
                      width: double.infinity, padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primaryDark, AppTheme.primary],
                          begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(20)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(lang.t('total_credit'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('$currency ${fmt.format(totalCredit)}',
                            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        Row(children: [
                          _stat('${_customers.length}', lang.t('customers')),
                          const SizedBox(width: 28),
                          _stat('${owing.length}', lang.t('owing')),
                          const SizedBox(width: 28),
                          _stat('$cleared', lang.t('cleared')),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 20),

                    // ── Stat Cards ──────────────────────
                    // 2 columns on phones, 4 in a row on tablets / landscape;
                    // cards keep a phone-like height instead of growing tall.
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 4,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 4 : 2,
                        crossAxisSpacing: 12, mainAxisSpacing: 12,
                        mainAxisExtent: 112 * MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.5),
                      ),
                      itemBuilder: (_, i) => [
                        StatCard(title: lang.t('credit_given'), value: '$currency ${fmt.format(totalCredit)}', icon: Icons.trending_up, color: AppTheme.danger),
                        StatCard(title: lang.t('total_customers'), value: '${_customers.length}', icon: Icons.people, color: AppTheme.primary),
                        StatCard(title: lang.t('still_owing'), value: '${owing.length}', icon: Icons.warning_amber_rounded, color: AppTheme.warning,
                          arrowColor: AppTheme.primary,
                          onTap: owing.isEmpty ? null : () => _showOwingSheet(context, owing)),
                        StatCard(title: lang.t('accounts_clear'), value: '$cleared', icon: Icons.check_circle_outline, color: AppTheme.accent),
                      ][i],
                    ),
                    const SizedBox(height: 24),

                    // ── Top Owing ───────────────────────
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(lang.t('top_owing'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onBackground)),
                      Text('${owing.length} total', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                    ]),
                    const SizedBox(height: 10),
                  ]),
                ),
              ),

              // ── Customer list / empty ──────────────
              if (_initialLoad)
                const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator(color: AppTheme.primary))))
              else if (owing.isEmpty)
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cs.surface, borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.outlineVariant.withOpacity(0.4))),
                    child: Column(children: [
                      Icon(Icons.check_circle_outline, size: 48, color: AppTheme.accent.withOpacity(0.5)),
                      const SizedBox(height: 8),
                      Text(lang.t('all_clear'), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text(lang.t('no_one_owes'), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                    ]),
                  ),
                ))
              else
                SliverList(delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final c = owing[i < 5 ? i : 4];
                    return CustomerCard(
                      name: c.name, phone: c.phone, totalCredit: c.totalCredit,
                      currency: currency,
                      onTap: () => Navigator.push(ctx, MaterialPageRoute(
                          builder: (_) => CustomerProfileScreen(customer: c))));
                  },
                  childCount: owing.length > 5 ? 5 : owing.length,
                )),

              // Room for the floating Add Credit button, so the last items can scroll above it
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
    );
  }

  void _showReminderSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReminderSheet(
        customers: List.from(_dueReminders),
        user: widget.user,
        onAllSent: () => setState(() {
          _dueReminders = [];
          _remindersDismissed = true;
        }),
      ),
    );
  }

  void _showQuickCreditSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QuickCreditSheet(customers: _customers),
    );
  }

  void _showOwingSheet(BuildContext context, List<CustomerModel> owing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OwingSheet(customers: owing, user: widget.user),
    );
  }

  static const _kLangFlags = {
    'en': '🇬🇧', 'ti': '🇪🇷', 'am': '🇪🇹', 'pt': '🇦🇴',
  };

  static const _kLangs = [
    {'code': 'en', 'name': 'English',   'flag': '🇬🇧'},
    {'code': 'ti', 'name': 'ትግርኛ',      'flag': '🇪🇷'},
    {'code': 'am', 'name': 'አማርኛ',      'flag': '🇪🇹'},
    {'code': 'pt', 'name': 'Português', 'flag': '🇦🇴'},
  ];

  void _showLangPicker(BuildContext context, LangProvider lang) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text(lang.t('language'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ..._kLangs.map((l) {
            final selected = l['code'] == lang.lang;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Text(l['flag']!, style: const TextStyle(fontSize: 26)),
              title: Text(l['name']!, style: TextStyle(
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? AppTheme.primary : cs.onSurface)),
              trailing: selected
                  ? const Icon(Icons.check_circle, color: AppTheme.primary)
                  : Icon(Icons.radio_button_unchecked, color: cs.outlineVariant),
              onTap: () { lang.setLang(l['code']!); Navigator.pop(context); },
            );
          }),
        ]),
      ),
    );
  }

  Widget _stat(String value, String label) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
    Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
  ]);
}

// ── Reminder Banner Tile ──────────────────────────────────
class _ReminderBannerTile extends StatelessWidget {
  final int count;
  final LangProvider lang;
  final VoidCallback onSend;
  final VoidCallback onDismiss;
  const _ReminderBannerTile({
    required this.count, required this.lang,
    required this.onSend, required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppTheme.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.warning.withValues(alpha: 0.4)),
      ),
      // Message on its own line, actions underneath — a side-by-side button
      // squeezed the text to one word per line on small phones / large text.
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.notifications_active_rounded, color: AppTheme.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count ${count == 1 ? lang.t('reminders_due_one') : lang.t('reminders_due')}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.warning),
            ),
          ),
          InkWell(
            onTap: onDismiss,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.close, size: 16, color: cs.onSurfaceVariant),
            ),
          ),
        ]),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
          onPressed: onSend,
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.warning,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            visualDensity: VisualDensity.compact,
          ),
          child: Text(lang.t('send_reminders'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ),
      ]),
    );
  }
}

// ── Reminder Sheet ────────────────────────────────────────
class _ReminderSheet extends StatefulWidget {
  final List<CustomerModel> customers;
  final UserModel? user;
  final VoidCallback onAllSent;
  const _ReminderSheet({required this.customers, required this.user, required this.onAllSent});
  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<_ReminderSheet> {
  late List<CustomerModel> _pending;
  final Set<String> _sending = {};

  @override
  void initState() {
    super.initState();
    _pending = List.from(widget.customers);
  }

  Future<void> _sendReminder(CustomerModel c) async {
    setState(() => _sending.add(c.id));
    final lang = context.read<LangProvider>();
    final msg = ReminderService.buildMessage(
      customerName: c.name,
      shopName: widget.user?.shopName ?? 'the shop',
      currency: widget.user?.currencySymbol ?? 'UGX',
      balance: c.totalCredit,
      lang: lang.lang,
    );
    final url = ReminderService.buildWhatsAppUrl(c.phone, msg);
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    await FirebaseService.updateReminderSent(c.id);
    if (mounted) {
      setState(() {
        _sending.remove(c.id);
        _pending.removeWhere((x) => x.id == c.id);
      });
      if (_pending.isEmpty) {
        Navigator.pop(context);
        widget.onAllSent();
      }
    }
  }

  Future<void> _markSent(CustomerModel c) async {
    await FirebaseService.updateReminderSent(c.id);
    if (mounted) {
      setState(() => _pending.removeWhere((x) => x.id == c.id));
      if (_pending.isEmpty) {
        Navigator.pop(context);
        widget.onAllSent();
      }
    }
  }

  String _reminderLabel(CustomerModel c, LangProvider lang) {
    final days = ReminderService.daysSinceReminder(c);
    if (days < 0) return lang.t('never_reminded');
    return '$days ${lang.t('days_ago')}';
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    final fmt = NumberFormat('#,##0', 'en_US');
    final currency = widget.user?.currencySymbol ?? 'UGX';
    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(children: [
        const SizedBox(height: 12),
        Container(width: 40, height: 4,
          decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            const Icon(Icons.notifications_active_rounded, color: AppTheme.warning, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(
              '${lang.t('send_reminders')} (${_pending.length})',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface),
            )),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(lang.t('dismiss')),
            ),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: _pending.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle_outline, size: 48, color: AppTheme.accent),
                  const SizedBox(height: 8),
                  Text(lang.t('all_clear'), style: TextStyle(color: cs.onSurfaceVariant)),
                ]))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _pending.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                  itemBuilder: (_, i) {
                    final c = _pending[i];
                    final isSending = _sending.contains(c.id);
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.warning.withValues(alpha: 0.15),
                        child: Text(
                          c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                          style: const TextStyle(color: AppTheme.warning, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '$currency ${fmt.format(c.totalCredit)}  ·  ${_reminderLabel(c, lang)}',
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                      trailing: isSending
                          ? const SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.warning))
                          : Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                tooltip: lang.t('mark_sent'),
                                icon: const Icon(Icons.check_circle_outline, size: 20),
                                color: AppTheme.accent,
                                onPressed: () => _markSent(c),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF25D366),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                  textStyle: const TextStyle(fontSize: 12),
                                ),
                                icon: const Icon(Icons.send, size: 14),
                                label: Text(lang.t('remind')),
                                onPressed: () => _sendReminder(c),
                              ),
                            ]),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

// ── Quick Credit Sheet ─────────────────────────────────────
class _QuickCreditSheet extends StatefulWidget {
  final List<CustomerModel> customers;
  const _QuickCreditSheet({required this.customers});
  @override
  State<_QuickCreditSheet> createState() => _QuickCreditSheetState();
}

class _QuickCreditSheetState extends State<_QuickCreditSheet> {
  final _searchCtrl = TextEditingController();
  late List<CustomerModel> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = List.from(widget.customers);
    _searchCtrl.addListener(_filter);
  }

  @override
  void dispose() { _searchCtrl.dispose(); super.dispose(); }

  void _filter() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = q.isEmpty
          ? List.from(widget.customers)
          : widget.customers.where((c) =>
              c.name.toLowerCase().contains(q) || c.phone.contains(q)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(children: [
        Container(width: 40, height: 4,
          decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Text(lang.t('select_customer'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface)),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchCtrl,
            autofocus: true,
            decoration: InputDecoration(
              hintText: lang.t('search_customer'),
              prefixIcon: const Icon(Icons.search, size: 20),
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.4),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _filtered.isEmpty
              ? Center(child: Text(lang.t('no_results'),
                  style: TextStyle(color: cs.onSurfaceVariant)))
              : ListView.builder(
                  itemCount: _filtered.length,
                  itemBuilder: (_, i) {
                    final c = _filtered[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
                        child: Text(
                          c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                          style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: c.phone.isNotEmpty ? Text(c.phone) : null,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => AddTransactionScreen(
                            customerID: c.id,
                            customerName: c.name,
                            type: 'credit',
                            customerPhone: c.phone,
                          ),
                        ));
                      },
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

// ── Owing Sheet ───────────────────────────────────────────
class _OwingSheet extends StatefulWidget {
  final List<CustomerModel> customers;
  final UserModel? user;
  const _OwingSheet({required this.customers, required this.user});
  @override
  State<_OwingSheet> createState() => _OwingSheetState();
}

class _OwingSheetState extends State<_OwingSheet> {
  final Set<String> _sending = {};

  Future<void> _sendReminder(CustomerModel c) async {
    setState(() => _sending.add(c.id));
    final lang = context.read<LangProvider>();
    final msg = ReminderService.buildMessage(
      customerName: c.name,
      shopName: widget.user?.shopName ?? 'the shop',
      currency: widget.user?.currencySymbol ?? 'UGX',
      balance: c.totalCredit,
      lang: lang.lang,
    );
    final url = ReminderService.buildWhatsAppUrl(c.phone, msg);
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    await FirebaseService.updateReminderSent(c.id);
    if (mounted) setState(() => _sending.remove(c.id));
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    final fmt = NumberFormat('#,##0', 'en_US');
    final currency = widget.user?.currencySymbol ?? 'UGX';
    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(children: [
        const SizedBox(height: 12),
        Container(width: 40, height: 4,
          decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            const Icon(Icons.warning_amber_rounded, color: AppTheme.warning, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(
              '${lang.t('still_owing')} (${widget.customers.length})',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface),
            )),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(lang.t('dismiss')),
            ),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: widget.customers.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.check_circle_outline, size: 48, color: AppTheme.accent),
                  const SizedBox(height: 8),
                  Text(lang.t('all_clear'), style: TextStyle(color: cs.onSurfaceVariant)),
                ]))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: widget.customers.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                  itemBuilder: (_, i) {
                    final c = widget.customers[i];
                    final isSending = _sending.contains(c.id);
                    return ListTile(
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => CustomerProfileScreen(customer: c),
                        ));
                      },
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.danger.withValues(alpha: 0.15),
                        child: Text(
                          c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                          style: const TextStyle(color: AppTheme.danger, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '$currency ${fmt.format(c.totalCredit)}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.danger, fontWeight: FontWeight.w600),
                      ),
                      trailing: isSending
                          ? const SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.warning))
                          : ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF25D366),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                minimumSize: Size.zero,
                                textStyle: const TextStyle(fontSize: 12),
                              ),
                              icon: const Icon(Icons.send, size: 14),
                              label: Text(lang.t('remind')),
                              onPressed: c.phone.isEmpty ? null : () => _sendReminder(c),
                            ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

class _AccessBadge extends StatelessWidget {
  final UserModel user;
  final int trialDays;
  final LangProvider lang;
  const _AccessBadge({required this.user, required this.trialDays, required this.lang});

  @override
  Widget build(BuildContext context) {
    final state = user.accessState(trialDays);
    final (color, label) = switch (state) {
      AccessState.active => (AppTheme.accent, '⭐ ${lang.t('premium')}'),
      AccessState.trial => (AppTheme.warning, '🎁 ${lang.t('badge_trial')} · ${user.daysLeft(trialDays)}d'),
      AccessState.expired => (AppTheme.danger, '⚠️ ${lang.t('badge_expired')}'),
    };
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRoutes.subscription),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
      ),
    );
  }
}

/// Shown when the account is expired, or when the trial / subscription
/// ends within the next 7 days.
class _AccessBanner extends StatelessWidget {
  final UserModel user;
  final int trialDays;
  final LangProvider lang;
  const _AccessBanner({required this.user, required this.trialDays, required this.lang});

  static bool shouldShow(UserModel user, int trialDays) {
    if (user.role == 'admin') return false;
    final state = user.accessState(trialDays);
    return state == AccessState.expired || user.daysLeft(trialDays) <= 7;
  }

  @override
  Widget build(BuildContext context) {
    final state = user.accessState(trialDays);
    final days = user.daysLeft(trialDays);
    final expired = state == AccessState.expired;
    final color = expired ? AppTheme.danger : AppTheme.warning;
    final title = expired
        ? lang.t('access_expired_title')
        : state == AccessState.trial
            ? (days == 1 ? lang.t('trial_day_left_one') : lang.t('trial_days_left').replaceAll('{n}', '$days'))
            : lang.t('sub_ends_soon').replaceAll('{n}', '$days');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(children: [
        Icon(expired ? Icons.lock_clock_rounded : Icons.timer_outlined, color: color, size: 28),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
          if (expired) ...[
            const SizedBox(height: 2),
            Text(lang.t('read_only_msg'),
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface)),
          ],
        ])),
        const SizedBox(width: 8),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: () => Navigator.pushNamed(context, AppRoutes.subscription),
          child: Text(lang.t('activate_now'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}
