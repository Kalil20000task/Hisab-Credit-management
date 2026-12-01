// lib/services/billing_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

class BillingService {
  static final _db = FirebaseFirestore.instance;

  // ── Thresholds ───────────────────────────────────────────
  static const int customerThreshold = 30;

  // Approximate EUR exchange rates (for threshold & price scaling)
  static const Map<String, double> _eurRate = {
    'UGX': 4800, 'ETB': 60,   'USD': 1.1,  'EUR': 1.0,
    'KES': 140,  'TZS': 2800, 'RWF': 1400, 'BIF': 3200,
    'SSP': 200,  'CDF': 2900, 'ERN': 16,   'NGN': 1650,
    'GHS': 16,   'AOA': 1000, 'ZAR': 20,   'GBP': 0.85,
    'INR': 92,   'AED': 4.0,
  };

  /// Transaction threshold in local currency (≈ 200 EUR equivalent)
  static double txThreshold(String currency) =>
      200.0 * (_eurRate[currency] ?? 1.0);

  /// Base price in local currency (≈ 0.80 EUR — the first bill amount at thresholds)
  static double basePrice(String currency) =>
      0.80 * (_eurRate[currency] ?? 1.0);

  // ── Formula ──────────────────────────────────────────────
  // bill = P × (customerRatio + txRatio) / 2
  // Equal weighting of both factors. First bill ≈ 0.80 EUR. Max = 10× base.
  static double calculateAmount({
    required int customers,
    required double txTotal,
    required String currency,
  }) {
    if (customers < customerThreshold) return 0;
    final txThresh = txThreshold(currency);
    if (txTotal < txThresh) return 0;
    final P = basePrice(currency);
    final cRatio = customers / customerThreshold;
    final tRatio = txTotal / txThresh;
    return (P * (cRatio + tRatio) / 2).clamp(0, P * 10);
  }

  static String currentMonth() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}';
  }

  // ── Firestore operations ─────────────────────────────────

  /// Get existing bill for current month, or generate one if thresholds exceeded.
  /// Returns null if user is below thresholds.
  static Future<AppBillModel?> getOrGenerateBill({
    required String ownerUID,
    required int customerCount,
    required double txTotal,
    required String currency,
  }) async {
    try {
      final month = currentMonth();
      final col = _db.collection('users').doc(ownerUID).collection('app_bills');
      final existing = await col.where('month', isEqualTo: month).limit(1).get();
      if (existing.docs.isNotEmpty) {
        return AppBillModel.fromFirestore(existing.docs.first);
      }
      final amount = calculateAmount(
          customers: customerCount, txTotal: txTotal, currency: currency);
      if (amount <= 0) return null;
      final ref = col.doc();
      final now = DateTime.now();
      final bill = AppBillModel(
        id: ref.id, month: month, amount: amount, currency: currency,
        customerCount: customerCount, txTotal: txTotal,
        status: 'pending', ignoredCount: 0,
        createdAt: now, nextReminderAt: now.add(const Duration(days: 20)),
      );
      await ref.set(bill.toMap());
      return bill;
    } catch (_) {
      return null;
    }
  }

  /// Get the latest unpaid bill (any month).
  static Future<AppBillModel?> getLatestUnpaidBill(String ownerUID) async {
    try {
      final snap = await _db
          .collection('users').doc(ownerUID)
          .collection('app_bills')
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      return AppBillModel.fromFirestore(snap.docs.first);
    } catch (_) {
      return null;
    }
  }

  /// Returns true if the user is blocked (unpaid bill ignored 3+ times).
  static Future<bool> isBlocked(String ownerUID) async {
    final bill = await getLatestUnpaidBill(ownerUID);
    return bill != null && bill.isBlocked;
  }

  /// Increment ignore count. Returns updated model.
  static Future<AppBillModel?> ignoreBill(String ownerUID, String billId) async {
    final ref = _db
        .collection('users').doc(ownerUID)
        .collection('app_bills').doc(billId);
    await ref.update({'ignoredCount': FieldValue.increment(1)});
    final doc = await ref.get();
    return AppBillModel.fromFirestore(doc);
  }

  /// Mark bill as paid (honor system — manual verification later).
  static Future<void> markAsPaid(String ownerUID, String billId) async {
    await _db
        .collection('users').doc(ownerUID)
        .collection('app_bills').doc(billId)
        .update({'status': 'paid', 'paidAt': FieldValue.serverTimestamp()});
  }

  /// Sample payment destinations per currency. Replace with real accounts before launch.
  static List<Map<String, String>> paymentDestinations(String currency) {
    switch (currency) {
      case 'ETB':
        return [
          {'method': 'TeleBirr', 'number': '0912 345 678', 'name': 'Hisab App'},
          {'method': 'CBE Birr', 'number': '1000 123 456 78', 'name': 'Hisab App'},
        ];
      case 'USD':
      case 'EUR':
      case 'GBP':
        return [
          {'method': 'PayPal / Bank', 'number': 'pay@hisab.app', 'name': 'Hisab App'},
        ];
      default:
        return [
          {'method': 'MTN MoMo', 'number': '0771 234 567', 'name': 'Hisab App'},
          {'method': 'Airtel Money', 'number': '0751 234 567', 'name': 'Hisab App'},
        ];
    }
  }
}
