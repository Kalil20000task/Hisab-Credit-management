// lib/screens/owner/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../services/local_cache_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_state.dart';
import '../owner/customer_screens.dart';
import '../shared/help_screen.dart';
import '../shared/support_screen.dart';
import '../../services/support_service.dart';

class SettingsScreen extends StatefulWidget {
  final UserModel? user;
  final VoidCallback? onUpdate;
  const SettingsScreen({super.key, this.user, this.onUpdate});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _editing = false;
  bool _loading = false;
  late TextEditingController _nameCtrl;
  late TextEditingController _shopCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _waCtrl;
  CurrencyOption _currency = kCurrencies.first;
  CountryCode _waCountry = kCountryCodes.first;
  // Created once so the Help & Support badge doesn't resubscribe on every rebuild
  final Stream<int> _unreadStream = SupportService.unreadReplies();

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user?.name ?? '');
    _shopCtrl = TextEditingController(text: widget.user?.shopName ?? '');
    _phoneCtrl = TextEditingController(text: widget.user?.phone ?? '');
    _waCtrl = TextEditingController(text: _stripCode(widget.user?.whatsappNumber ?? ''));
    final saved = kCurrencies.where((c) => c.code == widget.user?.currency);
    if (saved.isNotEmpty) _currency = saved.first;
  }

  String _stripCode(String phone) {
    for (final cc in kCountryCodes) {
      if (phone.startsWith(cc.code)) return phone.substring(cc.code.length);
    }
    return phone;
  }

  // Sync local edit state when the streamed user changes (e.g. after save or
  // on first load when user arrives after initState ran with widget.user==null).
  @override
  void didUpdateWidget(SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_editing || _loading) return;
    final u = widget.user;
    if (u == null) return;
    if (u.name != oldWidget.user?.name) _nameCtrl.text = u.name;
    if (u.shopName != oldWidget.user?.shopName) _shopCtrl.text = u.shopName;
    if (u.phone != oldWidget.user?.phone) _phoneCtrl.text = u.phone;
    if (u.whatsappNumber != oldWidget.user?.whatsappNumber) {
      _waCtrl.text = _stripCode(u.whatsappNumber);
    }
    if (u.currency != oldWidget.user?.currency) {
      final match = kCurrencies.where((c) => c.code == u.currency);
      if (match.isNotEmpty) setState(() => _currency = match.first);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _shopCtrl.dispose();
    _phoneCtrl.dispose(); _waCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    // WhatsApp number is mandatory — receipts are sent from and show it
    final waDigits = _waCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (waDigits.length < 7) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.read<LangProvider>().t('wa_required_error')),
          backgroundColor: AppTheme.danger));
      return;
    }
    setState(() => _loading = true);
    try {
      final local = waDigits.startsWith('0') ? waDigits.substring(1) : waDigits;
      final fullWa = '${_waCountry.code}$local';
      await FirebaseService.updateUserProfile(
        uid: FirebaseService.currentUserId!,
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        shopName: _shopCtrl.text.trim(),
        whatsappNumber: fullWa,
        currency: _currency.code,
        currencySymbol: _currency.symbol,
      );
      final user = await FirebaseService.getUserById(FirebaseService.currentUserId!);
      if (user != null) await LocalCacheService.saveUser(user);
      widget.onUpdate?.call();
      if (mounted) {
        setState(() => _editing = false);
        final lang = context.read<LangProvider>();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(lang.t('profile_updated')),
            backgroundColor: AppTheme.accent));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    final lang = context.read<LangProvider>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(lang.t('sign_out')),
        content: Text(lang.t('logout_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(lang.t('cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true),
              child: Text(lang.t('sign_out'), style: const TextStyle(color: AppTheme.danger))),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseService.logout();
      // AuthGate (root) shows the Welcome screen once signed out
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final themeP = context.watch<ThemeProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.t('settings')),
        actions: [
          if (!_editing)
            TextButton(onPressed: () => setState(() => _editing = true),
                child: Text(lang.t('edit'), style: const TextStyle(color: Colors.white)))
          else
            TextButton(onPressed: _loading ? null : _saveProfile,
                child: Text(lang.t('save'), style: const TextStyle(color: Colors.white))),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Avatar
        Center(child: CircleAvatar(
          radius: 40, backgroundColor: AppTheme.primary.withOpacity(0.1),
          child: Text(
            widget.user?.name.isNotEmpty == true ? widget.user!.name[0].toUpperCase() : '?',
            style: const TextStyle(fontSize: 32, color: AppTheme.primary, fontWeight: FontWeight.bold)),
        )),
        const SizedBox(height: 8),
        Center(child: Text(widget.user?.email ?? '',
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13))),
        const SizedBox(height: 24),

        // Profile
        _card(lang.t('profile'), Icons.person_outline, cs, [
          if (_editing) ...[
            _editField(_nameCtrl, lang.t('full_name'), Icons.person_outline),
            const SizedBox(height: 12),
            _editField(_shopCtrl, lang.t('shop_name'), Icons.store_outlined),
            const SizedBox(height: 12),
            _editField(_phoneCtrl, lang.t('phone_number'), Icons.phone_outlined, type: TextInputType.phone),
          ] else ...[
            _infoRow(Icons.person_outline, lang.t('full_name'), widget.user?.name ?? '-', cs),
            _infoRow(Icons.store_outlined, lang.t('shop_name'), widget.user?.shopName ?? '-', cs),
            _infoRow(Icons.phone_outlined, lang.t('phone_number'), widget.user?.phone ?? '-', cs),
            _infoRow(Icons.email_outlined, lang.t('email'), widget.user?.email ?? '-', cs),
          ],
        ]),
        const SizedBox(height: 16),

        // WhatsApp
        _card(lang.t('whatsapp'), Icons.message, cs, [
          if (_editing) ...[
            Text(lang.t('whatsapp_number'), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            const SizedBox(height: 8),
            Row(children: [
              GestureDetector(
                onTap: () {
                  String search = '';
                  showModalBottomSheet(
                    context: context, isScrollControlled: true,
                    backgroundColor: cs.surface,
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                    builder: (_) => StatefulBuilder(builder: (ctx, set) => SizedBox(
                      height: MediaQuery.of(context).size.height * 0.7,
                      child: Column(children: [
                        const SizedBox(height: 12),
                        Container(width: 40, height: 4, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2))),
                        const SizedBox(height: 12),
                        const Text('Country Code', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        Padding(padding: const EdgeInsets.all(12),
                          child: TextField(autofocus: true,
                            onChanged: (v) => set(() => search = v.toLowerCase()),
                            decoration: const InputDecoration(hintText: 'Search...', prefixIcon: Icon(Icons.search), isDense: true))),
                        Expanded(child: ListView(children: kCountryCodes
                          .where((c) => search.isEmpty || c.name.toLowerCase().contains(search) || c.code.contains(search))
                          .map((c) => ListTile(
                            leading: Text(c.flag, style: const TextStyle(fontSize: 20)),
                            title: Text(c.name),
                            trailing: Text(c.code, style: TextStyle(
                              color: c.code == _waCountry.code ? AppTheme.primary : cs.onSurfaceVariant,
                              fontWeight: FontWeight.w600)),
                            onTap: () { setState(() => _waCountry = c); Navigator.pop(context); },
                          )).toList())),
                      ]),
                    )),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                  decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outlineVariant.withOpacity(0.5))),
                  child: Row(children: [
                    Text(_waCountry.flag, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 4),
                    Text(_waCountry.code, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface, fontSize: 13)),
                    Icon(Icons.arrow_drop_down, size: 16, color: cs.onSurfaceVariant),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: _waCtrl, keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(hintText: '771234567',
                      prefixIcon: Icon(Icons.message, color: Color(0xFF25D366))))),
            ]),
          ] else
            _infoRow(Icons.message, lang.t('whatsapp_number'),
                widget.user?.whatsappNumber.isNotEmpty == true ? widget.user!.whatsappNumber : 'Not set', cs),
        ]),
        const SizedBox(height: 16),

        // Currency
        _card(lang.t('currency'), Icons.currency_exchange, cs, [
          if (_editing)
            ListTile(contentPadding: EdgeInsets.zero,
              leading: Text(_currency.flag, style: const TextStyle(fontSize: 24)),
              title: Text(_currency.name),
              trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(8)),
                child: Text(_currency.symbol, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              onTap: () => showModalBottomSheet(
                context: context, isScrollControlled: true,
                backgroundColor: cs.surface,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                builder: (_) => SizedBox(height: MediaQuery.of(context).size.height * 0.65,
                  child: Column(children: [
                    const SizedBox(height: 12),
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 12),
                    Text(lang.t('currency'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const Divider(),
                    Expanded(child: ListView(children: kCurrencies.map((c) => ListTile(
                      leading: Text(c.flag, style: const TextStyle(fontSize: 22)),
                      title: Text(c.name),
                      trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: c.code == _currency.code ? AppTheme.primary : cs.outlineVariant.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8)),
                        child: Text(c.symbol, style: TextStyle(fontWeight: FontWeight.bold,
                          color: c.code == _currency.code ? Colors.white : cs.onSurfaceVariant))),
                      onTap: () { setState(() => _currency = c); Navigator.pop(context); },
                    )).toList())),
                  ])),
              ),
            )
          else
            _infoRow(Icons.currency_exchange, lang.t('currency'),
                '${widget.user?.currency ?? 'UGX'} (${widget.user?.currencySymbol ?? 'UGX'})', cs),
        ]),
        const SizedBox(height: 16),

        // Appearance — theme + language
        _card(lang.t('appearance'), Icons.palette_outlined, cs, [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(lang.t('theme'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.onSurface)),
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(value: ThemeMode.light, icon: const Icon(Icons.light_mode, size: 15), label: Text(lang.t('light_theme'), style: const TextStyle(fontSize: 11))),
                ButtonSegment(value: ThemeMode.dark, icon: const Icon(Icons.dark_mode, size: 15), label: Text(lang.t('dark_theme'), style: const TextStyle(fontSize: 11))),
                ButtonSegment(value: ThemeMode.system, icon: const Icon(Icons.phone_android, size: 15), label: Text(lang.t('system_theme'), style: const TextStyle(fontSize: 11))),
              ],
              selected: {themeP.mode},
              onSelectionChanged: (s) => themeP.setMode(s.first),
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
            ),
          ]),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(lang.t('language'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.onSurface)),
            GestureDetector(
              onTap: () => _showLangPicker(context, lang, cs),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(_langFlag(lang.lang), style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(_langDisplayName(lang.lang), style: const TextStyle(
                    color: AppTheme.primary, fontWeight: FontWeight.w600, fontSize: 12)),
                  const SizedBox(width: 4),
                  const Icon(Icons.expand_more, color: AppTheme.primary, size: 16),
                ]),
              ),
            ),
          ]),
        ]),
        const SizedBox(height: 16),

        // Reminders
        _card(lang.t('auto_reminders'), Icons.notifications_outlined, cs, [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(lang.t('auto_reminders'),
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.onSurface)),
              const SizedBox(height: 2),
              Text(lang.t('auto_reminders_sub'),
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ])),
            Switch(
              value: widget.user?.autoRemindersEnabled ?? true,
              activeColor: AppTheme.primary,
              onChanged: (val) {
                final uid = widget.user?.id;
                if (uid != null) FirebaseService.setAutoReminders(uid, val);
              },
            ),
          ]),
        ]),
        const SizedBox(height: 16),

        // Help & Support
        _card(lang.t('help_support'), Icons.support_agent_rounded, cs, [
          _navRow(Icons.menu_book_outlined, lang.t('help_faq'), cs,
              () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpScreen()))),
          StreamBuilder<int>(
            stream: _unreadStream,
            builder: (_, snap) {
              final unread = snap.data ?? 0;
              return _navRow(Icons.chat_bubble_outline_rounded, lang.t('contact_support'), cs,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
                  badge: unread > 0 ? lang.t('support_new_reply') : null);
            },
          ),
        ]),
        const SizedBox(height: 16),

        // Activity
        _card(lang.t('activity'), Icons.bar_chart, cs, [
          _infoRow(Icons.people_outline, lang.t('customers_added'), '${widget.user?.customersCount ?? 0}', cs),
          _infoRow(Icons.swap_horiz, lang.t('transactions'), '${widget.user?.transactionsCount ?? 0}', cs),
          _infoRow(Icons.receipt_long_outlined, lang.t('receipts_sent'), '${widget.user?.receiptsCount ?? 0}', cs),
        ]),
        const SizedBox(height: 32),

        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.danger,
            side: const BorderSide(color: AppTheme.danger),
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: Text(lang.t('sign_out'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 32),
      ]),
    );
  }

  static const _kLangs = [
    {'code': 'en', 'name': 'English',    'flag': '🇬🇧'},
    {'code': 'ti', 'name': 'ትግርኛ',       'flag': '🇪🇷'},
    {'code': 'am', 'name': 'አማርኛ',       'flag': '🇪🇹'},
    {'code': 'pt', 'name': 'Português',  'flag': '🇦🇴'},
  ];

  String _langFlag(String code) =>
      _kLangs.firstWhere((l) => l['code'] == code, orElse: () => _kLangs.first)['flag']!;

  String _langDisplayName(String code) =>
      _kLangs.firstWhere((l) => l['code'] == code, orElse: () => _kLangs.first)['name']!;

  void _showLangPicker(BuildContext context, LangProvider lang, ColorScheme cs) {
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

  Widget _card(String title, IconData icon, ColorScheme cs, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surface, borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.4))),
      child: Padding(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 18, color: AppTheme.primary),
            const SizedBox(width: 8),
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: cs.onSurface)),
          ]),
          const SizedBox(height: 14),
          ...children,
        ])),
    );
  }

  Widget _navRow(IconData icon, String label, ColorScheme cs, VoidCallback onTap, {String? badge}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Icon(icon, size: 20, color: AppTheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(label,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: cs.onSurface))),
          if (badge != null)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppTheme.danger, borderRadius: BorderRadius.circular(10)),
              child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
        ]),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, ColorScheme cs) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Icon(icon, size: 16, color: AppTheme.primary),
        const SizedBox(width: 10),
        Text('$label: ', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
        Expanded(child: Text(value, style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w500, fontSize: 13))),
      ]),
    );
  }

  Widget _editField(TextEditingController ctrl, String label, IconData icon,
      {TextInputType type = TextInputType.text}) {
    return TextField(controller: ctrl, keyboardType: type,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)));
  }
}
