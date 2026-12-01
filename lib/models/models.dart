// lib/models/models.dart
import 'package:cloud_firestore/cloud_firestore.dart';

enum AccessState { trial, active, expired }

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String shopName;
  final String role;
  final String status;
  final DateTime dateJoined;
  final DateTime lastActive;
  final int customersCount;
  final int transactionsCount;
  final int receiptsCount;
  final String subscriptionStatus;
  final String currency;        // e.g. 'UGX', 'KES', 'USD'
  final String currencySymbol;  // e.g. 'UGX', 'KSh', '$'
  final String whatsappNumber;  // shop owner WhatsApp number
  final bool onboardingDone;    // whether onboarding was completed
  final bool autoRemindersEnabled; // send debt reminders every 30 days
  final DateTime? subscriptionExpiry; // paid access until (set by admin)
  final DateTime? trialEndsAt;        // only for accounts that existed before trials

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.shopName,
    required this.role,
    required this.status,
    required this.dateJoined,
    required this.lastActive,
    required this.customersCount,
    required this.transactionsCount,
    required this.receiptsCount,
    this.subscriptionStatus = 'free',
    this.currency = 'UGX',
    this.currencySymbol = 'UGX',
    this.whatsappNumber = '',
    this.onboardingDone = false,
    this.autoRemindersEnabled = true,
    this.subscriptionExpiry,
    this.trialEndsAt,
  });

  /// Number printed on receipts — the WhatsApp number, falling back to the old
  /// shop phone for accounts created before WhatsApp became mandatory.
  String get contactNumber => whatsappNumber.isNotEmpty ? whatsappNumber : phone;

  // ── Access (free trial → offline-paid subscription) ────────
  // Keep in sync with getAccessInfo() in hsab-admin/lib/utils.ts.

  DateTime trialEnd(int trialDays) =>
      trialEndsAt ?? dateJoined.add(Duration(days: trialDays));

  bool get hasPaidAccess =>
      subscriptionStatus == 'active' &&
      subscriptionExpiry != null &&
      subscriptionExpiry!.isAfter(DateTime.now());

  AccessState accessState(int trialDays) {
    if (role == 'admin' || hasPaidAccess) return AccessState.active;
    if (trialEnd(trialDays).isAfter(DateTime.now())) return AccessState.trial;
    return AccessState.expired;
  }

  /// When the current access period ends (trial end or subscription end).
  DateTime accessUntil(int trialDays) {
    final trial = trialEnd(trialDays);
    final sub = subscriptionExpiry;
    return (sub != null && sub.isAfter(trial)) ? sub : trial;
  }

  /// Whole days left in the current period (0 when expired).
  int daysLeft(int trialDays) {
    final diff = accessUntil(trialDays).difference(DateTime.now());
    if (diff.isNegative) return 0;
    return (diff.inHours / 24).ceil();
  }

  /// Expired accounts are read-only: no new customers, credits or payments.
  bool canWrite(int trialDays) => accessState(trialDays) != AccessState.expired;

  /// Short ID owners quote when paying; the admin panel searches by it.
  String get shortId => id.length >= 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase();

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      phone: d['phone'] ?? '',
      shopName: d['shopName'] ?? '',
      role: d['role'] ?? 'owner',
      status: d['status'] ?? 'active',
      dateJoined: (d['dateJoined'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastActive: (d['lastActive'] as Timestamp?)?.toDate() ?? DateTime.now(),
      customersCount: d['customersCount'] ?? 0,
      transactionsCount: d['transactionsCount'] ?? 0,
      receiptsCount: d['receiptsCount'] ?? 0,
      subscriptionStatus: d['subscriptionStatus'] ?? 'free',
      currency: d['currency'] ?? 'UGX',
      currencySymbol: d['currencySymbol'] ?? 'UGX',
      whatsappNumber: d['whatsappNumber'] ?? '',
      onboardingDone: d['onboardingDone'] ?? false,
      autoRemindersEnabled: d['autoRemindersEnabled'] ?? true,
      subscriptionExpiry: (d['subscriptionExpiry'] as Timestamp?)?.toDate(),
      trialEndsAt: (d['trialEndsAt'] as Timestamp?)?.toDate(),
    );
  }

  // toMap for Firestore writes — uses Timestamp
  Map<String, dynamic> toFirestoreMap() => {
    'name': name, 'email': email, 'phone': phone, 'shopName': shopName,
    'role': role, 'status': status,
    'dateJoined': Timestamp.fromDate(dateJoined),
    'lastActive': Timestamp.fromDate(lastActive),
    'customersCount': customersCount,
    'transactionsCount': transactionsCount,
    'receiptsCount': receiptsCount,
    'subscriptionStatus': subscriptionStatus,
    'currency': currency,
    'currencySymbol': currencySymbol,
    'whatsappNumber': whatsappNumber,
    'onboardingDone': onboardingDone,
    'autoRemindersEnabled': autoRemindersEnabled,
  };

  // toMap for JSON/local cache — uses ISO string (no Timestamp)
  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name, 'email': email, 'phone': phone, 'shopName': shopName,
    'role': role, 'status': status,
    'dateJoined': dateJoined.toIso8601String(),
    'lastActive': lastActive.toIso8601String(),
    'customersCount': customersCount,
    'transactionsCount': transactionsCount,
    'receiptsCount': receiptsCount,
    'subscriptionStatus': subscriptionStatus,
    'currency': currency,
    'currencySymbol': currencySymbol,
    'whatsappNumber': whatsappNumber,
    'onboardingDone': onboardingDone,
    'autoRemindersEnabled': autoRemindersEnabled,
  };
}

class CustomerModel {
  final String id;
  final String ownerID;
  final String name;
  final String phone;
  final double totalCredit;
  final DateTime dateAdded;
  final DateTime? lastReminderSentAt;

  CustomerModel({
    required this.id, required this.ownerID, required this.name,
    required this.phone, required this.totalCredit, required this.dateAdded,
    this.lastReminderSentAt,
  });

  factory CustomerModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CustomerModel(
      id: doc.id, ownerID: d['ownerID'] ?? '', name: d['name'] ?? '',
      phone: d['phone'] ?? '',
      totalCredit: (d['totalCredit'] ?? 0).toDouble(),
      dateAdded: (d['dateAdded'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastReminderSentAt: (d['lastReminderSentAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'ownerID': ownerID, 'name': name, 'phone': phone,
    'totalCredit': totalCredit, 'dateAdded': Timestamp.fromDate(dateAdded),
    if (lastReminderSentAt != null)
      'lastReminderSentAt': Timestamp.fromDate(lastReminderSentAt!),
  };
}

class TransactionModel {
  final String id;
  final String customerID;
  final String ownerID;
  final double amount;
  final String type;
  final String notes;
  final DateTime date;
  final bool receiptSent;
  final bool receiptPending; // receipt wanted but not sent yet (e.g. offline)

  TransactionModel({
    required this.id, required this.customerID, required this.ownerID,
    required this.amount, required this.type, required this.notes,
    required this.date, required this.receiptSent, this.receiptPending = false,
  });

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return TransactionModel(
      id: doc.id, customerID: d['customerID'] ?? '',
      ownerID: d['ownerID'] ?? '',
      amount: (d['amount'] ?? 0).toDouble(),
      type: d['type'] ?? 'credit', notes: d['notes'] ?? '',
      date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      receiptSent: d['receiptSent'] ?? false,
      receiptPending: d['receiptPending'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'customerID': customerID, 'ownerID': ownerID, 'amount': amount,
    'type': type, 'notes': notes, 'date': Timestamp.fromDate(date),
    'receiptSent': receiptSent,
  };
}

// Currency options
class CurrencyOption {
  final String code, symbol, name, flag;
  const CurrencyOption(this.code, this.symbol, this.name, this.flag);
}

const List<CurrencyOption> kCurrencies = [
  CurrencyOption('UGX', 'UGX', 'Ugandan Shilling', '🇺🇬'),
  CurrencyOption('KES', 'KSh', 'Kenyan Shilling', '🇰🇪'),
  CurrencyOption('TZS', 'TSh', 'Tanzanian Shilling', '🇹🇿'),
  CurrencyOption('RWF', 'RWF', 'Rwandan Franc', '🇷🇼'),
  CurrencyOption('BIF', 'BIF', 'Burundian Franc', '🇧🇮'),
  CurrencyOption('SSP', 'SSP', 'South Sudanese Pound', '🇸🇸'),
  CurrencyOption('CDF', 'CDF', 'Congolese Franc', '🇨🇩'),
  CurrencyOption('ETB', 'ETB', 'Ethiopian Birr', '🇪🇹'),
  CurrencyOption('ERN', 'Nfk', 'Eritrean Nakfa', '🇪🇷'),
  CurrencyOption('NGN', '₦', 'Nigerian Naira', '🇳🇬'),
  CurrencyOption('GHS', 'GH₵', 'Ghanaian Cedi', '🇬🇭'),
  CurrencyOption('AOA', 'Kz', 'Angolan Kwanza', '🇦🇴'),
  CurrencyOption('ZAR', 'R', 'South African Rand', '🇿🇦'),
  CurrencyOption('USD', '\$', 'US Dollar', '🇺🇸'),
  CurrencyOption('EUR', '€', 'Euro', '🇪🇺'),
  CurrencyOption('GBP', '£', 'British Pound', '🇬🇧'),
  CurrencyOption('INR', '₹', 'Indian Rupee', '🇮🇳'),
  CurrencyOption('AED', 'AED', 'UAE Dirham', '🇦🇪'),
];

// ── Support chat messages ───────────────────────────────
// support_chats/{ownerUID}/messages — see SupportService.
class ChatMessage {
  final String id;
  final String sender;   // user | admin
  final String text;
  final String category; // question | problem | payment | suggestion ('' for admin)
  final DateTime createdAt;
  final bool pending;    // written offline, not delivered yet

  ChatMessage({required this.id, required this.sender, required this.text,
      required this.category, required this.createdAt, this.pending = false});

  bool get fromAdmin => sender == 'admin';

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      sender: d['sender'] ?? 'user',
      text: d['text'] ?? '',
      category: d['category'] ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      pending: doc.metadata.hasPendingWrites,
    );
  }
}
