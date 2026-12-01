// lib/screens/owner/customer_screens.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../services/local_cache_service.dart';
import '../../services/receipt_service.dart';
import '../../services/connectivity_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_state.dart';
import '../../utils/access_guard.dart';
import '../../widgets/common_widgets.dart';
import 'add_transaction_screen.dart';

// ─── COUNTRY CODES ────────────────────────────────────────
class CountryCode {
  final String name, flag, code;
  const CountryCode(this.name, this.flag, this.code);
}

const List<CountryCode> kCountryCodes = [
  // ── Africa ─────────────────────────────────────────────
  CountryCode('Algeria','🇩🇿','+213'),
  CountryCode('Angola','🇦🇴','+244'),
  CountryCode('Benin','🇧🇯','+229'),
  CountryCode('Botswana','🇧🇼','+267'),
  CountryCode('Burkina Faso','🇧🇫','+226'),
  CountryCode('Burundi','🇧🇮','+257'),
  CountryCode('Cameroon','🇨🇲','+237'),
  CountryCode('Cape Verde','🇨🇻','+238'),
  CountryCode('Central African Rep.','🇨🇫','+236'),
  CountryCode('Chad','🇹🇩','+235'),
  CountryCode('Comoros','🇰🇲','+269'),
  CountryCode('DR Congo','🇨🇩','+243'),
  CountryCode('Republic of Congo','🇨🇬','+242'),
  CountryCode('Djibouti','🇩🇯','+253'),
  CountryCode('Egypt','🇪🇬','+20'),
  CountryCode('Equatorial Guinea','🇬🇶','+240'),
  CountryCode('Eritrea','🇪🇷','+291'),
  CountryCode('Eswatini','🇸🇿','+268'),
  CountryCode('Ethiopia','🇪🇹','+251'),
  CountryCode('Gabon','🇬🇦','+241'),
  CountryCode('Gambia','🇬🇲','+220'),
  CountryCode('Ghana','🇬🇭','+233'),
  CountryCode('Guinea','🇬🇳','+224'),
  CountryCode('Guinea-Bissau','🇬🇼','+245'),
  CountryCode('Ivory Coast','🇨🇮','+225'),
  CountryCode('Kenya','🇰🇪','+254'),
  CountryCode('Lesotho','🇱🇸','+266'),
  CountryCode('Liberia','🇱🇷','+231'),
  CountryCode('Libya','🇱🇾','+218'),
  CountryCode('Madagascar','🇲🇬','+261'),
  CountryCode('Malawi','🇲🇼','+265'),
  CountryCode('Mali','🇲🇱','+223'),
  CountryCode('Mauritania','🇲🇷','+222'),
  CountryCode('Mauritius','🇲🇺','+230'),
  CountryCode('Morocco','🇲🇦','+212'),
  CountryCode('Mozambique','🇲🇿','+258'),
  CountryCode('Namibia','🇳🇦','+264'),
  CountryCode('Niger','🇳🇪','+227'),
  CountryCode('Nigeria','🇳🇬','+234'),
  CountryCode('Rwanda','🇷🇼','+250'),
  CountryCode('São Tomé & Príncipe','🇸🇹','+239'),
  CountryCode('Senegal','🇸🇳','+221'),
  CountryCode('Seychelles','🇸🇨','+248'),
  CountryCode('Sierra Leone','🇸🇱','+232'),
  CountryCode('Somalia','🇸🇴','+252'),
  CountryCode('South Africa','🇿🇦','+27'),
  CountryCode('South Sudan','🇸🇸','+211'),
  CountryCode('Sudan','🇸🇩','+249'),
  CountryCode('Tanzania','🇹🇿','+255'),
  CountryCode('Togo','🇹🇬','+228'),
  CountryCode('Tunisia','🇹🇳','+216'),
  CountryCode('Uganda','🇺🇬','+256'),
  CountryCode('Zambia','🇿🇲','+260'),
  CountryCode('Zimbabwe','🇿🇼','+263'),
  // ── Americas ────────────────────────────────────────────
  CountryCode('Argentina','🇦🇷','+54'),
  CountryCode('Bahamas','🇧🇸','+1242'),
  CountryCode('Barbados','🇧🇧','+1246'),
  CountryCode('Belize','🇧🇿','+501'),
  CountryCode('Bolivia','🇧🇴','+591'),
  CountryCode('Brazil','🇧🇷','+55'),
  CountryCode('Canada','🇨🇦','+1'),
  CountryCode('Chile','🇨🇱','+56'),
  CountryCode('Colombia','🇨🇴','+57'),
  CountryCode('Costa Rica','🇨🇷','+506'),
  CountryCode('Cuba','🇨🇺','+53'),
  CountryCode('Dominican Republic','🇩🇴','+1809'),
  CountryCode('Ecuador','🇪🇨','+593'),
  CountryCode('El Salvador','🇸🇻','+503'),
  CountryCode('Guatemala','🇬🇹','+502'),
  CountryCode('Haiti','🇭🇹','+509'),
  CountryCode('Honduras','🇭🇳','+504'),
  CountryCode('Jamaica','🇯🇲','+1876'),
  CountryCode('Mexico','🇲🇽','+52'),
  CountryCode('Nicaragua','🇳🇮','+505'),
  CountryCode('Panama','🇵🇦','+507'),
  CountryCode('Paraguay','🇵🇾','+595'),
  CountryCode('Peru','🇵🇪','+51'),
  CountryCode('Trinidad & Tobago','🇹🇹','+1868'),
  CountryCode('United States','🇺🇸','+1'),
  CountryCode('Uruguay','🇺🇾','+598'),
  CountryCode('Venezuela','🇻🇪','+58'),
  // ── Asia ───────────────────────────────────────────────
  CountryCode('Afghanistan','🇦🇫','+93'),
  CountryCode('Armenia','🇦🇲','+374'),
  CountryCode('Azerbaijan','🇦🇿','+994'),
  CountryCode('Bahrain','🇧🇭','+973'),
  CountryCode('Bangladesh','🇧🇩','+880'),
  CountryCode('Bhutan','🇧🇹','+975'),
  CountryCode('Brunei','🇧🇳','+673'),
  CountryCode('Cambodia','🇰🇭','+855'),
  CountryCode('China','🇨🇳','+86'),
  CountryCode('Cyprus','🇨🇾','+357'),
  CountryCode('Georgia','🇬🇪','+995'),
  CountryCode('India','🇮🇳','+91'),
  CountryCode('Indonesia','🇮🇩','+62'),
  CountryCode('Iran','🇮🇷','+98'),
  CountryCode('Iraq','🇮🇶','+964'),
  CountryCode('Israel','🇮🇱','+972'),
  CountryCode('Japan','🇯🇵','+81'),
  CountryCode('Jordan','🇯🇴','+962'),
  CountryCode('Kazakhstan','🇰🇿','+77'),
  CountryCode('Kuwait','🇰🇼','+965'),
  CountryCode('Kyrgyzstan','🇰🇬','+996'),
  CountryCode('Laos','🇱🇦','+856'),
  CountryCode('Lebanon','🇱🇧','+961'),
  CountryCode('Malaysia','🇲🇾','+60'),
  CountryCode('Maldives','🇲🇻','+960'),
  CountryCode('Mongolia','🇲🇳','+976'),
  CountryCode('Myanmar','🇲🇲','+95'),
  CountryCode('Nepal','🇳🇵','+977'),
  CountryCode('Oman','🇴🇲','+968'),
  CountryCode('Pakistan','🇵🇰','+92'),
  CountryCode('Philippines','🇵🇭','+63'),
  CountryCode('Qatar','🇶🇦','+974'),
  CountryCode('Saudi Arabia','🇸🇦','+966'),
  CountryCode('Singapore','🇸🇬','+65'),
  CountryCode('South Korea','🇰🇷','+82'),
  CountryCode('Sri Lanka','🇱🇰','+94'),
  CountryCode('Syria','🇸🇾','+963'),
  CountryCode('Taiwan','🇹🇼','+886'),
  CountryCode('Tajikistan','🇹🇯','+992'),
  CountryCode('Thailand','🇹🇭','+66'),
  CountryCode('Timor-Leste','🇹🇱','+670'),
  CountryCode('Turkey','🇹🇷','+90'),
  CountryCode('Turkmenistan','🇹🇲','+993'),
  CountryCode('UAE','🇦🇪','+971'),
  CountryCode('Uzbekistan','🇺🇿','+998'),
  CountryCode('Vietnam','🇻🇳','+84'),
  CountryCode('Yemen','🇾🇪','+967'),
  // ── Europe ─────────────────────────────────────────────
  CountryCode('Albania','🇦🇱','+355'),
  CountryCode('Andorra','🇦🇩','+376'),
  CountryCode('Austria','🇦🇹','+43'),
  CountryCode('Belarus','🇧🇾','+375'),
  CountryCode('Belgium','🇧🇪','+32'),
  CountryCode('Bosnia','🇧🇦','+387'),
  CountryCode('Bulgaria','🇧🇬','+359'),
  CountryCode('Croatia','🇭🇷','+385'),
  CountryCode('Czech Republic','🇨🇿','+420'),
  CountryCode('Denmark','🇩🇰','+45'),
  CountryCode('Estonia','🇪🇪','+372'),
  CountryCode('Finland','🇫🇮','+358'),
  CountryCode('France','🇫🇷','+33'),
  CountryCode('Germany','🇩🇪','+49'),
  CountryCode('Greece','🇬🇷','+30'),
  CountryCode('Hungary','🇭🇺','+36'),
  CountryCode('Iceland','🇮🇸','+354'),
  CountryCode('Ireland','🇮🇪','+353'),
  CountryCode('Italy','🇮🇹','+39'),
  CountryCode('Kosovo','🇽🇰','+383'),
  CountryCode('Latvia','🇱🇻','+371'),
  CountryCode('Liechtenstein','🇱🇮','+423'),
  CountryCode('Lithuania','🇱🇹','+370'),
  CountryCode('Luxembourg','🇱🇺','+352'),
  CountryCode('Malta','🇲🇹','+356'),
  CountryCode('Moldova','🇲🇩','+373'),
  CountryCode('Monaco','🇲🇨','+377'),
  CountryCode('Montenegro','🇲🇪','+382'),
  CountryCode('Netherlands','🇳🇱','+31'),
  CountryCode('North Macedonia','🇲🇰','+389'),
  CountryCode('Norway','🇳🇴','+47'),
  CountryCode('Poland','🇵🇱','+48'),
  CountryCode('Portugal','🇵🇹','+351'),
  CountryCode('Romania','🇷🇴','+40'),
  CountryCode('Russia','🇷🇺','+7'),
  CountryCode('Serbia','🇷🇸','+381'),
  CountryCode('Slovakia','🇸🇰','+421'),
  CountryCode('Slovenia','🇸🇮','+386'),
  CountryCode('Spain','🇪🇸','+34'),
  CountryCode('Sweden','🇸🇪','+46'),
  CountryCode('Switzerland','🇨🇭','+41'),
  CountryCode('Ukraine','🇺🇦','+380'),
  CountryCode('United Kingdom','🇬🇧','+44'),
  // ── Oceania ────────────────────────────────────────────
  CountryCode('Australia','🇦🇺','+61'),
  CountryCode('Fiji','🇫🇯','+679'),
  CountryCode('New Zealand','🇳🇿','+64'),
  CountryCode('Papua New Guinea','🇵🇬','+675'),
  CountryCode('Samoa','🇼🇸','+685'),
  CountryCode('Solomon Islands','🇸🇧','+677'),
  CountryCode('Tonga','🇹🇴','+676'),
  CountryCode('Vanuatu','🇻🇺','+678'),
];

// ─── CUSTOMER LIST ────────────────────────────────────────
class CustomerListScreen extends StatefulWidget {
  final bool embedded;
  const CustomerListScreen({super.key, this.embedded = false});
  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  String _search = '';
  List<CustomerModel> _customers = [];
  bool _firstLoad = true;
  String _currency = 'UGX';
  StreamSubscription? _sub;
  StreamSubscription? _userSub;

  @override
  void initState() {
    super.initState();
    // Load user currency live
    _userSub = FirebaseService.getUserStream(FirebaseService.currentUserId!).listen((u) {
      if (mounted && u != null) setState(() => _currency = u.currencySymbol);
    });
    _sub = FirebaseService.getCustomers(FirebaseService.currentUserId!)
        .listen((data) {
      if (mounted) setState(() { _customers = data; _firstLoad = false; });
    }, onError: (_) {
      if (mounted) setState(() => _firstLoad = false);
    });
  }

  @override
  void dispose() { _sub?.cancel(); _userSub?.cancel(); super.dispose(); }

  List<CustomerModel> get _filtered => _search.isEmpty
      ? _customers
      : _customers.where((c) =>
          c.name.toLowerCase().contains(_search) ||
          c.phone.contains(_search)).toList();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Row(children: [
              Expanded(child: Text(lang.t('customers'),
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: cs.onBackground))),
              if (!_firstLoad)
                Text('${_customers.length} ${_customers.length == 1 ? lang.t('customer_one') : lang.t('customers').toLowerCase()}',
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: InputDecoration(hintText: lang.t('search_customer'), prefixIcon: const Icon(Icons.search)),
            ),
          ),
          Expanded(
            child: _firstLoad
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                : _filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.people_outline,
                        title: _search.isEmpty ? lang.t('no_customers') : lang.t('no_results'),
                        subtitle: _search.isEmpty ? lang.t('no_customers_sub') : '')
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 100),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) => CustomerCard(
                          name: _filtered[i].name, phone: _filtered[i].phone,
                          totalCredit: _filtered[i].totalCredit,
                          currency: _currency,
                          onTap: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => CustomerProfileScreen(customer: _filtered[i]))),
                        ),
                      ),
          ),
        ]),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddCustomerScreen())),
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: Text(lang.t('add_customer'),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ─── ADD CUSTOMER ─────────────────────────────────────────
class AddCustomerScreen extends StatefulWidget {
  const AddCustomerScreen({super.key});
  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  bool _loadingContacts = false;
  CountryCode _country = kCountryCodes.first;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadDefaultCountry();
  }

  Future<void> _loadDefaultCountry() async {
    final user = await LocalCacheService.loadUser();
    if (user == null || user.whatsappNumber.isEmpty) return;
    final wa = user.whatsappNumber;
    final sorted = List<CountryCode>.from(kCountryCodes)
      ..sort((a, b) => b.code.length.compareTo(a.code.length));
    for (final c in sorted) {
      if (wa.startsWith(c.code)) {
        if (mounted) setState(() => _country = c);
        return;
      }
    }
  }

  @override
  void dispose() { _nameCtrl.dispose(); _phoneCtrl.dispose(); super.dispose(); }

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context, isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.divider, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            const Text('Select Country Code', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Padding(padding: const EdgeInsets.all(12),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setModal(() => _searchQuery = v.toLowerCase()),
                decoration: const InputDecoration(hintText: 'Search country...', prefixIcon: Icon(Icons.search), isDense: true),
              ),
            ),
            Expanded(child: ListView(children: kCountryCodes
              .where((c) => _searchQuery.isEmpty || c.name.toLowerCase().contains(_searchQuery) || c.code.contains(_searchQuery))
              .map((c) => ListTile(
                leading: Text(c.flag, style: const TextStyle(fontSize: 22)),
                title: Text(c.name),
                trailing: Text(c.code, style: TextStyle(
                  color: c.code == _country.code ? AppTheme.primary : null,
                  fontWeight: c.code == _country.code ? FontWeight.bold : FontWeight.normal)),
                selected: c.code == _country.code,
                selectedTileColor: AppTheme.primary.withOpacity(0.05),
                onTap: () { setState(() { _country = c; _searchQuery = ''; }); Navigator.pop(context); },
              )).toList(),
            )),
          ]),
        ),
      ),
    );
  }

  Future<void> _importFromContacts() async {
    final granted = await FlutterContacts.requestPermission(readonly: true);
    if (!granted) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<LangProvider>().t('contacts_denied'))),
      );
      return;
    }
    if (mounted) setState(() => _loadingContacts = true);
    try {
      final contacts = await FlutterContacts.getContacts(
        withProperties: true, withThumbnail: false);
      final withPhone = contacts.where((c) => c.phones.isNotEmpty).toList()
        ..sort((a, b) => a.displayName.compareTo(b.displayName));
      if (!mounted) return;
      setState(() => _loadingContacts = false);
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => _ContactPickerSheet(
          contacts: withPhone,
          onSelected: (name, phone) {
            setState(() {
              _nameCtrl.text = name;
              final cleaned = phone.replaceAll(RegExp(r'[\s\-()]'), '');
              if (cleaned.startsWith('+')) {
                final sorted = List<CountryCode>.from(kCountryCodes)
                  ..sort((a, b) => b.code.length.compareTo(a.code.length));
                for (final c in sorted) {
                  if (cleaned.startsWith(c.code)) {
                    _country = c;
                    _phoneCtrl.text = cleaned.substring(c.code.length);
                    return;
                  }
                }
              }
              _phoneCtrl.text = cleaned.replaceFirst(RegExp(r'^0'), '');
            });
          },
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _loadingContacts = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load contacts: $e')),
        );
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    // Expired accounts are read-only until activated
    if (!await AccessGuard.ensureCanWrite(context)) return;
    setState(() => _saving = true);
    try {
      await FirebaseService.addCustomer(
        ownerID: FirebaseService.currentUserId!,
        name: _nameCtrl.text.trim(),
        phone: '${_country.code}${_phoneCtrl.text.trim()}',
      );
      final online = await ConnectivityService.hasNetwork();
      if (!mounted) return;
      final lang = context.read<LangProvider>();
      // Navigate back immediately — stream auto-updates the list
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(online
              ? lang.t('customer_saved')
              : '${lang.t('customer_saved')}\n📵 ${lang.t('saved_offline')}'),
          backgroundColor: AppTheme.accent,
          duration: Duration(seconds: online ? 2 : 3)),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.danger),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(lang.t('add_customer'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.08), shape: BoxShape.circle),
              child: const Icon(Icons.person_add_outlined, size: 48, color: AppTheme.primary),
            )),
            const SizedBox(height: 16),
            _loadingContacts
                ? const Center(child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: CircularProgressIndicator(color: AppTheme.primary)))
                : SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _importFromContacts,
                      icon: const Icon(Icons.contacts_outlined),
                      label: Text(context.read<LangProvider>().t('import_contacts')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        side: const BorderSide(color: AppTheme.primary),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
            const SizedBox(height: 16),
            Row(children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('or enter manually', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ),
              const Expanded(child: Divider()),
            ]),
            const SizedBox(height: 16),
            Text(lang.t('customer_name'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: cs.onBackground)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameCtrl, textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(hintText: 'e.g. John Berhane', prefixIcon: const Icon(Icons.person_outline)),
              validator: (v) => v!.trim().isEmpty ? 'Please enter name' : null,
            ),
            const SizedBox(height: 20),
            Text(lang.t('phone_number'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: cs.onBackground)),
            const SizedBox(height: 8),
            Row(children: [
              GestureDetector(
                onTap: _showCountryPicker,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: cs.outlineVariant.withOpacity(0.5))),
                  child: Row(children: [
                    Text(_country.flag, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 6),
                    Text(_country.code, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                    Icon(Icons.arrow_drop_down, color: cs.onSurfaceVariant, size: 18),
                  ]),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: TextFormField(
                controller: _phoneCtrl, keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done, onFieldSubmitted: (_) => _save(),
                decoration: const InputDecoration(hintText: '771234567', prefixIcon: Icon(Icons.phone_outlined)),
                validator: (v) => v!.trim().isEmpty ? 'Please enter phone' : null,
              )),
            ]),
            const SizedBox(height: 6),
            Text('${_country.flag} ${_country.name} (${_country.code})',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            const SizedBox(height: 32),
            _saving
                ? const SizedBox(height: 52, child: Center(child: CircularProgressIndicator(color: AppTheme.primary)))
                : ElevatedButton.icon(onPressed: _save,
                    icon: const Icon(Icons.save_outlined), label: Text(lang.t('save_customer'))),
          ]),
        ),
      ),
    );
  }
}

// ─── CONTACT PICKER SHEET ─────────────────────────────────
class _ContactPickerSheet extends StatefulWidget {
  final List<Contact> contacts;
  final Function(String name, String phone) onSelected;
  const _ContactPickerSheet({required this.contacts, required this.onSelected});
  @override
  State<_ContactPickerSheet> createState() => _ContactPickerSheetState();
}

class _ContactPickerSheetState extends State<_ContactPickerSheet> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final filtered = widget.contacts.where((c) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return c.displayName.toLowerCase().contains(q) ||
          c.phones.any((p) => p.number.contains(q));
    }).toList();

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.82,
      child: Column(children: [
        const SizedBox(height: 12),
        Container(width: 40, height: 4,
            decoration: BoxDecoration(color: AppTheme.divider, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 12),
        Text('Import from Contacts (${widget.contacts.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              hintText: 'Search by name or number...',
              prefixIcon: Icon(Icons.search), isDense: true),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text('No contacts found', style: TextStyle(color: cs.onSurfaceVariant)))
              : ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final c = filtered[i];
                    final initial = c.displayName.isNotEmpty ? c.displayName[0].toUpperCase() : '?';
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.primary.withOpacity(0.1),
                        child: Text(initial, style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                      ),
                      title: Text(c.displayName, style: const TextStyle(fontWeight: FontWeight.w500)),
                      subtitle: Text(c.phones.first.number, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                      trailing: c.phones.length > 1
                          ? Text('+${c.phones.length - 1} more', style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant))
                          : null,
                      onTap: () {
                        if (c.phones.length == 1) {
                          widget.onSelected(c.displayName, c.phones.first.number);
                          Navigator.pop(context);
                        } else {
                          showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text(c.displayName),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: c.phones.map((p) => ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.phone_outlined, size: 18),
                                  title: Text(p.number),
                                  subtitle: Text(p.label.name, style: const TextStyle(fontSize: 11)),
                                  onTap: () {
                                    widget.onSelected(c.displayName, p.number);
                                    Navigator.pop(context);
                                    Navigator.pop(context);
                                  },
                                )).toList(),
                              ),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

// ─── CUSTOMER PROFILE ─────────────────────────────────────
class CustomerProfileScreen extends StatefulWidget {
  final CustomerModel customer;
  const CustomerProfileScreen({super.key, required this.customer});
  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  List<TransactionModel> _transactions = [];
  late CustomerModel _customer;
  bool _txLoaded = false;
  bool _sendingReceipt = false;
  String _currency = 'UGX';
  UserModel? _user;
  StreamSubscription? _txSub;
  StreamSubscription? _custSub;
  StreamSubscription? _userSub;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
    _listenTransactions();
    _custSub = FirebaseService.getCustomers(FirebaseService.currentUserId!).listen((list) {
      final updated = list.where((c) => c.id == _customer.id);
      if (updated.isNotEmpty && mounted) setState(() => _customer = updated.first);
    });
    _userSub = FirebaseService.getUserStream(FirebaseService.currentUserId!).listen((u) {
      if (mounted && u != null) setState(() { _user = u; _currency = u.currencySymbol; });
    });
  }

  // Live list of this customer's records. If the connection is ever dropped,
  // reconnect so new credits and receipt updates keep appearing instantly.
  void _listenTransactions() {
    _txSub?.cancel();
    _txSub = FirebaseService.getTransactions(_customer.id).listen((data) {
      if (mounted) setState(() { _transactions = data; _txLoaded = true; });
    }, onError: (_) {
      if (!mounted) return;
      setState(() => _txLoaded = true);
      Future.delayed(const Duration(seconds: 3), () { if (mounted) _listenTransactions(); });
    });
  }

  @override
  void dispose() { _txSub?.cancel(); _custSub?.cancel(); _userSub?.cancel(); super.dispose(); }

  /// Receipts wanted but not delivered yet (e.g. recorded while offline)
  List<TransactionModel> get _unsent =>
      _transactions.where((t) => t.receiptPending && !t.receiptSent).toList();

  /// Opens WhatsApp with a receipt for [txs] (or a recent-history summary) and
  /// marks them sent. Offline, nothing is opened and they stay unsent.
  Future<void> _sendReceipt(List<TransactionModel> txs,
      {bool summary = false, CustomerModel? customer}) async {
    if (txs.isEmpty || _sendingReceipt) return;
    final lang = context.read<LangProvider>();
    final messenger = ScaffoldMessenger.of(context);
    if (_customer.phone.replaceAll(RegExp(r'\D'), '').isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(lang.t('no_phone'))));
      return;
    }
    setState(() => _sendingReceipt = true);
    try {
      if (!await ConnectivityService.hasInternet()) {
        messenger.showSnackBar(SnackBar(
          content: Text('📵 ${lang.t('receipt_no_internet')}'),
          backgroundColor: AppTheme.warning));
        return;
      }
      final user = _user ?? await FirebaseService.getUserById(FirebaseService.currentUserId!);
      final opened = await ReceiptService.sendReceipt(
        customer: customer ?? _customer, transactions: txs,
        shopName: user?.shopName ?? 'My Shop', shopPhone: user?.contactNumber ?? '',
        currency: user?.currencySymbol ?? _currency,
        lang: lang.lang, summary: summary,
      );
      if (opened) {
        // Everything included in the message counts as sent
        final ids = txs.where((t) => !t.receiptSent).map((t) => t.id).toList();
        FirebaseService.markReceiptsSent(ids, FirebaseService.currentUserId!);
      } else {
        messenger.showSnackBar(SnackBar(
          content: Text(lang.t('wa_not_opened')), backgroundColor: AppTheme.danger));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _sendingReceipt = false);
    }
  }

  /// WhatsApp button: unsent receipts if there are any, otherwise a summary
  /// of the last 10 records.
  Future<void> _sendWhatsApp() {
    final unsent = _unsent;
    return unsent.isNotEmpty
        ? _sendReceipt(unsent)
        : _sendReceipt(_transactions.take(10).toList(), summary: true);
  }

  Future<void> _sendPDF() async {
    final langCode = context.read<LangProvider>().lang;
    setState(() => _sendingReceipt = true);
    try {
      final user = await FirebaseService.getUserById(FirebaseService.currentUserId!);
      await ReceiptService.generateAndSharePDF(
        customer: _customer, transactions: _transactions,
        shopName: user?.shopName ?? 'My Shop', shopPhone: user?.contactNumber ?? '',
        currency: user?.currencySymbol ?? 'UGX',
        ownerID: FirebaseService.currentUserId!,
        lang: langCode,
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _sendingReceipt = false);
    }
  }

  void _goToTx(String type) => Navigator.push(context, MaterialPageRoute(
    builder: (_) => AddTransactionScreen(
      customerID: _customer.id, customerName: _customer.name,
      type: type, customerPhone: _customer.phone)));

  // ── EDIT CUSTOMER DETAILS ─────────────────────────────
  void _showEditSheet() {
    final nameCtrl = TextEditingController(text: _customer.name);
    final phoneCtrl = TextEditingController(text: _customer.phone);
    final lang = context.read<LangProvider>();
    final cs = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          left: 24, right: 24, top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Handle
          Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          Text(lang.t('edit_customer'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cs.onSurface)),
          const SizedBox(height: 20),
          TextField(
            controller: nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: lang.t('customer_name'),
              prefixIcon: const Icon(Icons.person_outline)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: lang.t('phone_number'),
              prefixIcon: const Icon(Icons.phone_outlined)),
          ),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(lang.t('cancel')),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final phone = phoneCtrl.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(context);
                await FirebaseService.updateCustomer(
                  customerID: _customer.id,
                  name: name, phone: phone,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(lang.t('customer_updated')),
                    backgroundColor: AppTheme.accent));
                }
              },
              child: Text(lang.t('save')),
            )),
          ]),
          // Delete — only shown when customer has no outstanding debt
          if (_customer.totalCredit <= 0) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.danger,
                  side: const BorderSide(color: AppTheme.danger),
                  minimumSize: const Size(double.infinity, 48),
                ),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(lang.t('delete_customer')),
                onPressed: () async {
                  Navigator.pop(context);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text(lang.t('delete_customer')),
                      content: Text(lang.t('delete_confirm')),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false),
                            child: Text(lang.t('cancel'))),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(lang.t('delete'))),
                      ],
                    ),
                  );
                  if (confirm == true && mounted) {
                    await FirebaseService.deleteCustomer(
                      customerID: _customer.id,
                      ownerID: FirebaseService.currentUserId!,
                    );
                    if (mounted) {
                      Navigator.pop(context); // go back to customer list
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(lang.t('delete_done')),
                        backgroundColor: AppTheme.accent));
                    }
                  }
                },
              ),
            ),
          ],
        ]),
      ),
    );
  }

  // ── MARK ALL PAID ─────────────────────────────────────
  Future<void> _markAllPaid() async {
    final lang = context.read<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    final fmt = NumberFormat('#,##0', 'en_US');
    final balance = _customer.totalCredit;
    if (balance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.t('account_clear')),
        backgroundColor: AppTheme.accent));
      return;
    }
    final hasPhone = _customer.phone.replaceAll(RegExp(r'\D'), '').isNotEmpty;
    var sendReceipt = hasPhone;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(builder: (dialogCtx, setDialog) => AlertDialog(
        backgroundColor: cs.surface,
        title: Text(lang.t('all_paid_confirm'),
            style: TextStyle(color: cs.onSurface)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            '${lang.t('all_paid_msg')} $_currency ${fmt.format(balance)} ${lang.t('all_paid_msg2')}',
            style: TextStyle(color: cs.onSurfaceVariant)),
          if (hasPhone) ...[
            const SizedBox(height: 12),
            // Confirm the cleared balance to the customer on WhatsApp
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: sendReceipt,
              onChanged: (v) => setDialog(() => sendReceipt = v),
              secondary: const Icon(Icons.message, color: Color(0xFF25D366)),
              title: Text(lang.t('auto_send_wa'), style: TextStyle(fontSize: 14, color: cs.onSurface)),
            ),
          ],
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(lang.t('cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accent),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text('✅ ${lang.t('all_paid')}')),
        ],
      )),
    );
    if (confirm != true) return;

    final ownerID = FirebaseService.currentUserId!;
    final note = lang.t('all_paid_note');
    final txId = await FirebaseService.markAllPaid(
      customerID: _customer.id,
      ownerID: ownerID,
      currentBalance: balance,
      notes: note,
      receiptPending: sendReceipt,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(lang.t('all_paid_done')),
      backgroundColor: AppTheme.accent,
      duration: const Duration(seconds: 3)));

    if (sendReceipt && txId != null) {
      // Receipt: the full payment, and a balance of 0 ("fully paid ✅").
      // Offline, _sendReceipt leaves it in the unsent list with a Send button.
      await _sendReceipt(
        [TransactionModel(
          id: txId, customerID: _customer.id, ownerID: ownerID,
          amount: balance, type: 'payment', notes: note,
          date: DateTime.now(), receiptSent: false, receiptPending: true,
        )],
        customer: CustomerModel(
          id: _customer.id, ownerID: _customer.ownerID, name: _customer.name,
          phone: _customer.phone, totalCredit: 0, dateAdded: _customer.dateAdded,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    final isOwed = _customer.totalCredit > 0;
    final fmt = NumberFormat('#,##0', 'en_US');

    return Scaffold(
      appBar: AppBar(
        title: Text(_customer.name),
        backgroundColor: isOwed ? AppTheme.danger : AppTheme.primaryDark,
        actions: [
          if (_sendingReceipt)
            const Padding(padding: EdgeInsets.all(14),
              child: SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
          else
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (v) {
                if (v == 'wa') _sendWhatsApp();
                else if (v == 'pdf') _sendPDF();
                else if (v == 'edit') _showEditSheet();
                else if (v == 'paid') _markAllPaid();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Row(children: [
                  const Icon(Icons.edit_outlined, color: AppTheme.primary),
                  const SizedBox(width: 10),
                  Text(lang.t('edit_customer'))])),
                PopupMenuItem(value: 'paid', child: Row(children: [
                  const Icon(Icons.check_circle_outline, color: AppTheme.accent),
                  const SizedBox(width: 10),
                  Text(lang.t('all_paid'))])),
                PopupMenuItem(value: 'wa', child: Row(children: [
                  const Icon(Icons.message, color: Color(0xFF25D366)),
                  const SizedBox(width: 10), Text(lang.t('send_wa_menu'))])),
                PopupMenuItem(value: 'pdf', child: Row(children: [
                  const Icon(Icons.picture_as_pdf, color: AppTheme.danger),
                  const SizedBox(width: 10), Text(lang.t('share_pdf'))])),
              ],
            ),
        ],
      ),
      body: Column(children: [
        // Balance banner
        Container(
          width: double.infinity, padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isOwed ? [AppTheme.danger, const Color(0xFFFF6B6B)] : [AppTheme.primaryDark, AppTheme.primary],
              begin: Alignment.topLeft, end: Alignment.bottomRight)),
          child: Column(children: [
            CircleAvatar(
              radius: 28, backgroundColor: Colors.white.withOpacity(0.2),
              child: Text(_customer.name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold))),
            const SizedBox(height: 8),
            Text(_customer.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            Text(_customer.phone, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 14),
            Text('$_currency ${fmt.format(_customer.totalCredit)}',
                style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
            Text(isOwed ? lang.t('outstanding') : '✅ ${lang.t('account_clear')}',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),

        // Action buttons
        Container(
          color: cs.surface,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(children: [
            Row(children: [
              Expanded(child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger, minimumSize: const Size(0, 46)),
                icon: const Icon(Icons.add, size: 18),
                label: Text(lang.t('add_credit')),
                onPressed: () => _goToTx('credit'))),
              const SizedBox(width: 8),
              Expanded(child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accent, minimumSize: const Size(0, 46)),
                icon: const Icon(Icons.payments_outlined, size: 18),
                label: Text(lang.t('payment')),
                onPressed: () => _goToTx('payment'))),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    minimumSize: const Size(46, 46), padding: EdgeInsets.zero),
                onPressed: _sendingReceipt ? null : _sendWhatsApp,
                child: const Icon(Icons.message, size: 22)),
            ]),
            // "All Paid" button — only shows when customer has a balance
            if (isOwed) ...[
              const SizedBox(height: 8),
              SizedBox(width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                    minimumSize: const Size(0, 44)),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text('✅ ${lang.t('all_paid')}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: _markAllPaid)),
            ],
          ]),
        ),

        Divider(height: 1, color: cs.outlineVariant.withOpacity(0.3)),
        if (_unsent.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            decoration: BoxDecoration(
              color: AppTheme.warning.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.warning.withOpacity(0.4))),
            child: Row(children: [
              const Icon(Icons.schedule_send_rounded, color: Color(0xFFB26A00)),
              const SizedBox(width: 10),
              Expanded(child: Text(
                lang.t('unsent_receipts').replaceAll('{n}', '${_unsent.length}'),
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: cs.onSurface))),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12)),
                onPressed: _sendingReceipt ? null : () => _sendReceipt(_unsent),
                icon: const Icon(Icons.send_rounded, size: 16),
                label: Text(lang.t('send_all'), style: const TextStyle(fontSize: 12)),
              ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(lang.t('tx_history'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: cs.onBackground)),
            Text('${_transactions.length} ${_transactions.length == 1 ? lang.t('record_one') : lang.t('records')}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
          ]),
        ),

        Expanded(child: !_txLoaded
            ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
            : _transactions.isEmpty
                ? EmptyState(icon: Icons.receipt_long_outlined,
                    title: lang.t('no_transactions'), subtitle: lang.t('no_transactions_sub'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: _transactions.length,
                    itemBuilder: (_, i) {
                      final tx = _transactions[i];
                      return TransactionTile(
                        type: tx.type, amount: tx.amount,
                        notes: tx.notes, date: tx.date,
                        currency: _currency,
                        receiptSent: tx.receiptSent ? true : (tx.receiptPending ? false : null),
                        onSendReceipt: _sendingReceipt ? null : () => _sendReceipt([tx]),
                        sentLabel: lang.t('receipt_sent'),
                        unsentLabel: lang.t('receipt_not_sent'),
                      );
                    })),
      ]),
    );
  }
}
