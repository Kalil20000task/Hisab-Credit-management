// lib/screens/owner/add_transaction_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../services/receipt_service.dart';
import '../../services/connectivity_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../utils/access_guard.dart';

class AddTransactionScreen extends StatefulWidget {
  final String customerID, customerName, type, customerPhone;
  const AddTransactionScreen({
    super.key,
    required this.customerID,
    required this.customerName,
    required this.type,
    required this.customerPhone,
  });
  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _notesCtrl = TextEditingController();
  final _notesFocus = FocusNode();
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  bool _sendWhatsApp = true;
  UserModel? _user;
  StreamSubscription? _userSub;

  // Calculator-style amount: e.g. "5000+2000+300" → total 7300
  String _expr = '';
  String? _amountError;
  bool _keypadOpen = true;
  static final _grouped = NumberFormat('#,##0');

  @override
  void initState() {
    super.initState();
    _userSub = FirebaseService.getUserStream(FirebaseService.currentUserId!)
        .listen((u) { if (mounted && u != null) setState(() => _user = u); });
    // Typing notes uses the system keyboard, so hide our keypad meanwhile
    _notesFocus.addListener(() {
      if (_notesFocus.hasFocus && _keypadOpen) setState(() => _keypadOpen = false);
    });
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _notesCtrl.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  List<String> get _terms => _expr.split('+');
  String get _currentTerm => _terms.last;
  bool get _hasMultipleTerms => _terms.where((t) => t.isNotEmpty).length > 1;

  double get _total => _terms.fold(0.0, (sum, t) => sum + (double.tryParse(t) ?? 0));

  String _formatTerm(String t) {
    if (t.isEmpty) return t;
    final parts = t.split('.');
    final whole = _grouped.format(int.tryParse(parts[0]) ?? 0);
    return parts.length > 1 ? '$whole.${parts[1]}' : whole;
  }

  String _formatTotal(double v) =>
      v == v.roundToDouble() ? _grouped.format(v) : NumberFormat('#,##0.##').format(v);

  void _onKey(String key) {
    final term = _currentTerm;
    String next = _expr;
    switch (key) {
      case '⌫':
        if (next.isNotEmpty) next = next.substring(0, next.length - 1);
      case '+':
        // Only after a complete number; drop a dangling decimal point
        if (term.isEmpty) return;
        if (next.endsWith('.')) next = next.substring(0, next.length - 1);
        next += '+';
      case '.':
        if (term.contains('.')) return;
        next += term.isEmpty ? '0.' : '.';
      case '00':
        if (term.isEmpty || term == '0') return;
        next += '00';
      default: // single digit
        if (term == '0') next = next.substring(0, next.length - 1);
        next += key;
    }
    // Keep each number to a sane length (12 digits + decimals)
    final last = next.split('+').last.split('.');
    if (last[0].length > 12 || (last.length > 1 && last[1].length > 2)) return;
    setState(() { _expr = next; _amountError = null; });
  }

  void _openKeypad() {
    _notesFocus.unfocus();
    setState(() => _keypadOpen = true);
  }

  void _closeKeypadToNotes() {
    setState(() => _keypadOpen = false);
    _notesFocus.requestFocus();
  }

  Future<void> _save() async {
    if (_total <= 0) {
      setState(() { _amountError = 'Enter amount'; _keypadOpen = true; });
      _notesFocus.unfocus();
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final langCode = context.read<LangProvider>().lang;

    // Expired accounts are read-only until activated
    if (!await AccessGuard.ensureCanWrite(context)) return;

    setState(() => _saving = true);
    try {
      final amount = _total;
      final notes = _notesCtrl.text.trim();

      final wantsReceipt = _sendWhatsApp && widget.customerPhone.isNotEmpty;
      final ownerID = FirebaseService.currentUserId!;

      // Saved to the device instantly (offline too), synced when online.
      // receiptPending marks it as "unsent" until WhatsApp is actually opened.
      final txId = await FirebaseService.addTransaction(
        customerID: widget.customerID,
        ownerID: ownerID,
        amount: amount, type: widget.type, notes: notes,
        receiptPending: wantsReceipt,
      );
      final createdAt = DateTime.now();

      if (!mounted) return;
      final lang = context.read<LangProvider>();
      final messenger = ScaffoldMessenger.of(context);
      final savedMsg = widget.type == 'credit' ? lang.t('credit_saved') : lang.t('payment_saved');
      final online = wantsReceipt && await ConnectivityService.hasInternet();
      if (!mounted) return;

      // ── STEP 1: Navigate back immediately ──
      Navigator.pop(context);
      messenger.showSnackBar(SnackBar(
        content: Text(!wantsReceipt
            ? '✅ $savedMsg'
            : online
                ? '✅ $savedMsg ${lang.t('opening_wa')}'
                : '✅ $savedMsg\n📵 ${lang.t('receipt_saved_offline')}'),
        backgroundColor: online || !wantsReceipt ? AppTheme.accent : AppTheme.warning,
        duration: Duration(seconds: online || !wantsReceipt ? 2 : 4),
      ));

      // ── STEP 2: Send the WhatsApp receipt (online only) ──
      // Offline, it stays "unsent" on the customer page with a Send button.
      final user = _user;
      if (!online || user == null) return;
      await Future.delayed(const Duration(milliseconds: 400));
      // Local copy includes this transaction's balance change even before sync
      final customer = await FirebaseService.getCustomerCached(widget.customerID) ??
          CustomerModel(
            id: widget.customerID, ownerID: ownerID,
            name: widget.customerName, phone: widget.customerPhone,
            totalCredit: widget.type == 'credit' ? amount : -amount,
            dateAdded: createdAt,
          );
      final opened = await ReceiptService.sendReceipt(
        customer: customer,
        transactions: [TransactionModel(
          id: txId, customerID: widget.customerID, ownerID: ownerID,
          amount: amount, type: widget.type, notes: notes,
          date: createdAt, receiptSent: false,
        )],
        shopName: user.shopName, shopPhone: user.contactNumber,
        currency: user.currencySymbol, lang: langCode,
      );
      if (opened) FirebaseService.markReceiptSent(txId, ownerID);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppTheme.danger));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    final isCredit = widget.type == 'credit';
    final color = isCredit ? AppTheme.danger : AppTheme.accent;
    final currency = _user?.currencySymbol ?? 'UGX';

    return Scaffold(
      appBar: AppBar(
        title: Text(isCredit ? lang.t('add_credit') : lang.t('payment')),
        backgroundColor: color,
      ),
      body: ReadableWidth(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Customer card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.2))),
              child: Row(children: [
                CircleAvatar(backgroundColor: color.withOpacity(0.15),
                  child: Text(widget.customerName[0].toUpperCase(),
                      style: TextStyle(color: color, fontWeight: FontWeight.bold))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(lang.t(isCredit ? 'adding_credit_for' : 'recording_payment_from'),
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                  Text(widget.customerName,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: cs.onSurface)),
                  Text(widget.customerPhone, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ])),
              ]),
            ),
            const SizedBox(height: 24),

            // Amount
            Text('${lang.t('amount')} ($currency)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: cs.onBackground)),
            const SizedBox(height: 8),
            _AmountDisplay(
              currency: currency,
              color: color,
              expression: _terms.map(_formatTerm).join('  +  '),
              total: _hasMultipleTerms ? '${lang.t('amount_total')}: $currency ${_formatTotal(_total)}' : null,
              error: _amountError,
              active: _keypadOpen,
              onTap: _openKeypad,
            ),
            if (_keypadOpen) ...[
              const SizedBox(height: 6),
              Text(lang.t('amount_add_hint'),
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              const SizedBox(height: 10),
              _AmountKeypad(color: color, onKey: _onKey, onDone: _closeKeypadToNotes,
                  onClear: () => setState(() => _expr = '')),
            ],
            const SizedBox(height: 20),

            // Notes
            Text(lang.t('notes'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: cs.onBackground)),
            const SizedBox(height: 4),
            Text(lang.t('notes_sub'), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notesCtrl, focusNode: _notesFocus, maxLines: 3,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              decoration: InputDecoration(hintText: lang.t('notes_hint'), alignLabelWithHint: true),
            ),
            const SizedBox(height: 20),

            // WhatsApp toggle
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF25D366).withOpacity(0.2))),
              child: Row(children: [
                const Icon(Icons.message, color: Color(0xFF25D366), size: 22),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(lang.t('auto_send_wa'),
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: cs.onSurface)),
                  Text(widget.customerPhone.isNotEmpty
                      ? '${lang.t('will_send_to')} ${widget.customerPhone}'
                      : lang.t('no_phone'),
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ])),
                Switch(
                  value: _sendWhatsApp,
                  onChanged: (v) => setState(() => _sendWhatsApp = v),
                  activeColor: const Color(0xFF25D366),
                ),
              ]),
            ),
            const SizedBox(height: 32),

            _saving
                ? const SizedBox(height: 52, child: Center(child: CircularProgressIndicator(color: AppTheme.primary)))
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: color),
                    onPressed: _save,
                    icon: Icon(isCredit ? Icons.add : Icons.payments_outlined),
                    label: Text(_sendWhatsApp ? lang.t('save_send')
                        : (isCredit ? lang.t('save_credit') : lang.t('save_payment')))),
          ]),
        ),
      )),
    );
  }
}

// ── AMOUNT DISPLAY (tap to reopen keypad) ─────────────────
class _AmountDisplay extends StatelessWidget {
  final String currency, expression;
  final String? total, error;
  final Color color;
  final bool active;
  final VoidCallback onTap;
  const _AmountDisplay({
    required this.currency, required this.expression, required this.color,
    required this.active, required this.onTap, this.total, this.error,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final borderColor = error != null ? AppTheme.danger : (active ? color : cs.outlineVariant);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: active ? 2 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Row(children: [
              Text(currency, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  expression.isEmpty ? '0' : expression,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold,
                    color: expression.isEmpty ? cs.onSurfaceVariant.withValues(alpha: 0.5) : cs.onSurface),
                ),
              ),
            ]),
            // Always reserve this line so the keypad below never jumps when
            // the first "+" is pressed (it made users hit the wrong keys)
            const SizedBox(height: 6),
            Text(total == null ? ' ' : '= $total',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
          ]),
        ),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(left: 12, top: 6),
          child: Text(error!, style: const TextStyle(color: AppTheme.danger, fontSize: 12)),
        ),
    ]);
  }
}

// ── CALCULATOR KEYPAD ─────────────────────────────────────
class _AmountKeypad extends StatelessWidget {
  final Color color;
  final ValueChanged<String> onKey;
  final VoidCallback onDone, onClear;
  const _AmountKeypad({required this.color, required this.onKey, required this.onDone, required this.onClear});

  static const _rows = [
    ['7', '8', '9', '⌫'],
    ['4', '5', '6', '+'],
    ['1', '2', '3', '.'],
    ['00', '0', '✓'],
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(children: [
      for (final row in _rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            for (final k in row)
              Expanded(
                // "Done" spans two columns on the last row
                flex: k == '✓' ? 2 : 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _key(k, cs),
                ),
              ),
          ]),
        ),
    ]);
  }

  Widget _key(String k, ColorScheme cs) {
    final isPlus = k == '+';
    final isDone = k == '✓';
    final isBack = k == '⌫';
    final bg = isPlus || isDone ? color : cs.surfaceContainerHighest;
    final fg = isPlus || isDone ? Colors.white : cs.onSurface;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isDone ? onDone : () => onKey(k),
        onLongPress: isBack ? onClear : null, // long-press ⌫ clears everything
        child: SizedBox(
          height: 54,
          child: Center(
            child: isBack
                ? Icon(Icons.backspace_outlined, color: fg, size: 22)
                : isDone
                    ? Icon(Icons.check_rounded, color: fg, size: 26)
                    : Text(k, style: TextStyle(
                        fontSize: isPlus ? 28 : 22,
                        fontWeight: isPlus ? FontWeight.w800 : FontWeight.w600,
                        color: fg)),
          ),
        ),
      ),
    );
  }
}
