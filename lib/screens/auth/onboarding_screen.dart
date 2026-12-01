// lib/screens/auth/onboarding_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../services/local_cache_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../owner/customer_screens.dart';

// Single-page setup: business name → WhatsApp → language → currency.
// Business name and WhatsApp are required; language and currency default
// to the first option in their lists.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _langs = [
    (code: 'en', name: 'English',   sub: 'English',    flag: '🇬🇧'),
    (code: 'ti', name: 'ትግርኛ',      sub: 'Tigrinya',   flag: '🇪🇷'),
    (code: 'am', name: 'አማርኛ',      sub: 'Amharic',    flag: '🇪🇹'),
    (code: 'pt', name: 'Português', sub: 'Portuguese', flag: '🇦🇴'),
  ];

  final _formKey = GlobalKey<FormState>();
  final _shopCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  // Default country code matches the default currency (UGX)
  CountryCode _waCountry =
      kCountryCodes.firstWhere((c) => c.code == '+256', orElse: () => kCountryCodes.first);
  String _selectedLang = _langs.first.code;
  CurrencyOption _currency = kCurrencies.first;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Keep the language chosen on the Welcome screen (English by default)
    final current = context.read<LangProvider>().lang;
    if (_langs.any((l) => l.code == current)) _selectedLang = current;
  }

  @override
  void dispose() {
    _shopCtrl.dispose(); _waCtrl.dispose();
    super.dispose();
  }

  String get _waDigits => _waCtrl.text.replaceAll(RegExp(r'\D'), '');

  Future<void> _finish() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final uid = FirebaseService.currentUserId!;
      // Drop a leading 0 (local format) so "0771…" + "+256" doesn't become "+2560771…"
      final local = _waDigits.startsWith('0') ? _waDigits.substring(1) : _waDigits;
      final fullWa = '${_waCountry.code}$local';
      final shopName = _shopCtrl.text.trim();
      final displayName = FirebaseService.currentUser?.displayName ?? '';
      await FirebaseService.completeOnboarding(
        uid: uid,
        shopName: shopName,
        whatsappNumber: fullWa,
        currency: _currency.code,
        currencySymbol: _currency.symbol,
        // No separate shop phone — the WhatsApp number is the contact number
        phone: fullWa,
        // Email sign-ups don't ask for a name, so use the business name
        name: displayName.isEmpty ? shopName : null,
      );
      final user = await FirebaseService.getUserById(uid);
      if (user != null) await LocalCacheService.saveUser(user);
      if (!mounted) return;
      // The AuthGate (root) switches to the dashboard once onboardingDone is saved
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showCountryPicker() {
    final lang = context.read<LangProvider>();
    String search = '';
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, set) => SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.divider, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            Text(lang.t('select_country_code'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Padding(padding: const EdgeInsets.all(12),
              child: TextField(
                autofocus: true,
                onChanged: (v) => set(() => search = v.toLowerCase()),
                decoration: const InputDecoration(hintText: 'Search...', prefixIcon: Icon(Icons.search), isDense: true),
              ),
            ),
            Expanded(child: ListView(children: kCountryCodes
              .where((c) => search.isEmpty || c.name.toLowerCase().contains(search) || c.code.contains(search))
              .map((c) => ListTile(
                leading: Text(c.flag, style: const TextStyle(fontSize: 22)),
                title: Text(c.name),
                trailing: Text(c.code, style: TextStyle(color: c.code == _waCountry.code ? AppTheme.primary : AppTheme.textGray, fontWeight: FontWeight.w600)),
                selected: c.code == _waCountry.code,
                selectedTileColor: AppTheme.primary.withValues(alpha: 0.05),
                onTap: () { setState(() => _waCountry = c); Navigator.pop(sheetCtx); },
              )).toList(),
            )),
          ]),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.textDark)),
      );

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: ReadableWidth(child: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('🏪', style: TextStyle(fontSize: 44)),
                  const SizedBox(height: 12),
                  Text(lang.t('shop_title'),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                  const SizedBox(height: 6),
                  Text(lang.t('shop_sub'), style: const TextStyle(color: AppTheme.textGray, fontSize: 14)),
                  const SizedBox(height: 28),

                  // ── 1. Business name (required) ──────────
                  _label(lang.t('shop_label')),
                  TextFormField(
                    controller: _shopCtrl,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: lang.t('shop_hint'),
                      prefixIcon: const Icon(Icons.store_outlined),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? lang.t('shop_required_error') : null,
                  ),
                  const SizedBox(height: 20),

                  // ── 2. WhatsApp number (required) ────────
                  _label('${lang.t('whatsapp_number')} *'),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    InkWell(
                      onTap: _showCountryPicker,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.divider)),
                        child: Row(children: [
                          Text(_waCountry.flag, style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 6),
                          Text(_waCountry.code, style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textDark)),
                          const Icon(Icons.arrow_drop_down, color: AppTheme.textGray, size: 18),
                        ]),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _waCtrl,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          hintText: '771234567',
                          errorMaxLines: 3, // narrow field: let the message wrap
                          prefixIcon: Icon(Icons.message, color: Color(0xFF25D366)),
                        ),
                        validator: (_) => _waDigits.length < 7 ? lang.t('wa_required_error') : null,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Text(lang.t('wa_sub'), style: const TextStyle(fontSize: 12, color: AppTheme.textGray)),
                  const SizedBox(height: 20),

                  // ── 3. Language (default: first) ─────────
                  _label(lang.t('language')),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedLang,
                    isExpanded: true,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.language)),
                    items: _langs.map((l) => DropdownMenuItem(
                      value: l.code,
                      child: Text(l.name == l.sub ? '${l.flag}  ${l.name}' : '${l.flag}  ${l.name}  ·  ${l.sub}',
                          overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: (code) {
                      if (code == null) return;
                      setState(() => _selectedLang = code);
                      context.read<LangProvider>().setLang(code);
                    },
                  ),
                  const SizedBox(height: 20),

                  // ── 4. Currency (default: first) ─────────
                  _label(lang.t('currency')),
                  DropdownButtonFormField<String>(
                    initialValue: _currency.code,
                    isExpanded: true,
                    menuMaxHeight: 400,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.payments_outlined)),
                    items: kCurrencies.map((c) => DropdownMenuItem(
                      value: c.code,
                      child: Text('${c.flag}  ${c.name}  (${c.symbol})', overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: (code) {
                      if (code == null) return;
                      setState(() => _currency = kCurrencies.firstWhere((c) => c.code == code));
                    },
                  ),
                ]),
              ),
            ),

            // Finish button pinned to the bottom
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: _saving
                  ? const SizedBox(height: 52, child: Center(child: CircularProgressIndicator(color: AppTheme.primary)))
                  : ElevatedButton(
                      onPressed: _finish,
                      child: Text('🚀 ${lang.t('finish_setup')}'),
                    ),
            ),
          ]),
        ),
      )),
    );
  }
}
