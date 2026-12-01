// lib/services/firebase_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

class FirebaseService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;
  static final _googleSignIn = GoogleSignIn();

  static User? get currentUser => _auth.currentUser;
  static String? get currentUserId => _auth.currentUser?.uid;
  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  // ── EMAIL AUTH ────────────────────────────────────────
  static Future<UserCredential> login(String email, String password) async {
    if (kIsWeb) await _auth.setPersistence(Persistence.SESSION);
    return _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  static Future<UserCredential> register(String email, String password) async {
    if (kIsWeb) await _auth.setPersistence(Persistence.SESSION);
    return _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
  }

  static Future<void> logout() async {
    await _googleSignIn.signOut().catchError((_) {});
    await _auth.signOut();
  }

  // ── GOOGLE SIGN IN ────────────────────────────────────
  // Returns null if user cancelled, throws on real errors
  static Future<UserCredential?> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      provider.addScope('email');
      provider.addScope('profile');
      return await _auth.signInWithPopup(provider);
    } else {
      // Force account picker to show every time
      await _googleSignIn.signOut().catchError((_) {});
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // user cancelled
      final googleAuth = await googleUser.authentication;
      if (googleAuth.accessToken == null && googleAuth.idToken == null) {
        throw Exception('Google auth failed — could not get tokens. Check SHA-1 in Firebase Console.');
      }
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      return await _auth.signInWithCredential(credential);
    }
  }

  // ── USER DOCUMENT ─────────────────────────────────────
  static Future<void> createUserDocument({
    required String uid,
    required String name,
    required String email,
    String phone = '',
    String shopName = '',
  }) async {
    await _db.collection('users').doc(uid).set({
      'name': name, 'email': email.trim(), 'phone': phone, 'shopName': shopName,
      'role': 'owner', 'status': 'active',
      'dateJoined': FieldValue.serverTimestamp(),
      'lastActive': FieldValue.serverTimestamp(),
      'customersCount': 0, 'transactionsCount': 0, 'receiptsCount': 0,
      'subscriptionStatus': 'free',
      'currency': 'UGX', 'currencySymbol': 'UGX',
      'whatsappNumber': '', 'onboardingDone': false,
    });
  }

  static Future<bool> userDocExists(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.exists;
  }

  static Stream<UserModel?> getUserStream(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    });
  }

  static Future<UserModel?> getUserById(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (doc.exists) return UserModel.fromFirestore(doc);
    return null;
  }

  /// Installed app version, shown in the admin panel (who needs to update).
  static void reportAppVersion(String uid, String version, int build) {
    _db.collection('users').doc(uid).update({
      'appVersion': version, 'appBuild': build,
    }).catchError((_) {});
  }

  static Future<void> updateLastActive(String uid) async {
    try {
      await _db.collection('users').doc(uid).update({'lastActive': FieldValue.serverTimestamp()});
    } catch (_) {}
  }

  static Future<void> completeOnboarding({
    required String uid,
    required String shopName,
    required String whatsappNumber,
    required String currency,
    required String currencySymbol,
    String? phone,
    String? name, // only set when the account has no name yet (email sign-up)
  }) async {
    final data = <String, dynamic>{
      'shopName': shopName,
      'whatsappNumber': whatsappNumber,
      'currency': currency,
      'currencySymbol': currencySymbol,
      'onboardingDone': true,
    };
    if (phone != null && phone.isNotEmpty) data['phone'] = phone;
    if (name != null && name.isNotEmpty) data['name'] = name;
    await _db.collection('users').doc(uid).update(data);
  }

  static Future<void> updateUserProfile({
    required String uid,
    required String name,
    required String phone,
    required String shopName,
    required String whatsappNumber,
    required String currency,
    required String currencySymbol,
  }) async {
    await _db.collection('users').doc(uid).update({
      'name': name, 'phone': phone, 'shopName': shopName,
      'whatsappNumber': whatsappNumber,
      'currency': currency, 'currencySymbol': currencySymbol,
    });
  }

  // ── CUSTOMERS ─────────────────────────────────────────
  static Stream<List<CustomerModel>> getCustomers(String ownerID) {
    return _db.collection('customers')
        .where('ownerID', isEqualTo: ownerID)
        .snapshots(includeMetadataChanges: false)
        .map((snap) {
          final list = snap.docs.map((d) => CustomerModel.fromFirestore(d)).toList();
          list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
          return list;
        });
  }

  static Future<void> addCustomer({
    required String ownerID, required String name, required String phone,
  }) async {
    final batch = _db.batch();
    final custRef = _db.collection('customers').doc();
    batch.set(custRef, {
      'ownerID': ownerID, 'name': name, 'phone': phone,
      'totalCredit': 0.0, 'dateAdded': FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection('users').doc(ownerID), {'customersCount': FieldValue.increment(1)});
    // Fire and forget — saved to the offline cache instantly, synced when online.
    // (Awaiting commit() offline never completes, which froze the Save button.)
    batch.commit().catchError((_) {});
  }

  // ── TRANSACTIONS ──────────────────────────────────────
  static Stream<List<TransactionModel>> getTransactions(String customerID) {
    return _db.collection('transactions')
        .where('customerID', isEqualTo: customerID)
        // Security rules only allow reading your own records: without this
        // filter the server rejects the live query, so new credits/receipt
        // updates stopped appearing until the page was reopened.
        .where('ownerID', isEqualTo: currentUserId)
        .snapshots(includeMetadataChanges: false)
        .map((snap) {
          final list = snap.docs.map((d) => TransactionModel.fromFirestore(d)).toList();
          list.sort((a, b) => b.date.compareTo(a.date));
          return list;
        });
  }

  // Get today's transactions for a customer
  static Future<List<TransactionModel>> getTodayTransactions(String customerID) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    final snap = await _db.collection('transactions')
        .where('customerID', isEqualTo: customerID)
        // Security rules only allow reading your own records: without this
        // filter the server rejects the live query, so new credits/receipt
        // updates stopped appearing until the page was reopened.
        .where('ownerID', isEqualTo: currentUserId)
        .get();
    final list = snap.docs.map((d) => TransactionModel.fromFirestore(d)).toList();
    return list.where((tx) =>
        tx.date.isAfter(startOfDay) && tx.date.isBefore(endOfDay)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Returns the new transaction's ID (available immediately, even offline).
  static Future<String> addTransaction({
    required String customerID, required String ownerID,
    required double amount, required String type, required String notes,
    bool receiptPending = false, // a WhatsApp receipt is wanted but not sent yet
  }) async {
    final batch = _db.batch();
    final txRef = _db.collection('transactions').doc();
    batch.set(txRef, {
      'customerID': customerID, 'ownerID': ownerID, 'amount': amount,
      'type': type, 'notes': notes,
      // Device time = when the sale actually happened. A server timestamp would
      // be set at sync time, so offline records would show the wrong time.
      'date': Timestamp.fromDate(DateTime.now()),
      'createdAt': FieldValue.serverTimestamp(),
      'receiptSent': false,
      'receiptPending': receiptPending,
    });
    final delta = type == 'credit' ? amount : -amount;
    batch.update(_db.collection('customers').doc(customerID), {'totalCredit': FieldValue.increment(delta)});
    batch.update(_db.collection('users').doc(ownerID), {'transactionsCount': FieldValue.increment(1)});
    // Fire and forget — written to offline cache immediately, synced when online
    batch.commit().catchError((_) {});
    return txRef.id;
  }

  static Future<void> markReceiptSent(String txID, String ownerID) =>
      markReceiptsSent([txID], ownerID);

  static Future<void> markReceiptsSent(List<String> txIDs, String ownerID) async {
    if (txIDs.isEmpty) return;
    final batch = _db.batch();
    for (final id in txIDs) {
      batch.update(_db.collection('transactions').doc(id), {
        'receiptSent': true, 'receiptPending': false,
        'receiptSentAt': FieldValue.serverTimestamp(),
      });
    }
    batch.update(_db.collection('users').doc(ownerID), {'receiptsCount': FieldValue.increment(txIDs.length)});
    batch.commit().catchError((_) {});
  }

  // ── ADMIN ─────────────────────────────────────────────
  static Stream<List<UserModel>> getAllOwners() {
    return _db.collection('users').where('role', isEqualTo: 'owner').snapshots().map((snap) {
      final list = snap.docs.map((d) => UserModel.fromFirestore(d)).toList();
      list.sort((a, b) => b.dateJoined.compareTo(a.dateJoined));
      return list;
    });
  }

  static Future<void> setUserStatus(String uid, String status) async {
    await _db.collection('users').doc(uid).update({'status': status});
  }

  static Future<List<TransactionModel>> getRecentTransactionsByOwner(String ownerID) async {
    final snap = await _db.collection('transactions').where('ownerID', isEqualTo: ownerID).limit(10).get();
    final list = snap.docs.map((d) => TransactionModel.fromFirestore(d)).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  static Future<Map<String, int>> getAppStats() async {
    try {
      final o = await _db.collection('users').where('role', isEqualTo: 'owner').get();
      final c = await _db.collection('customers').get();
      final t = await _db.collection('transactions').get();
      final a = await _db.collection('users').where('role', isEqualTo: 'owner').where('status', isEqualTo: 'active').get();
      return {'owners': o.size, 'customers': c.size, 'transactions': t.size, 'active': a.size};
    } catch (_) { return {'owners': 0, 'customers': 0, 'transactions': 0, 'active': 0}; }
  }
  /// Customer as stored on this device, including writes not yet synced —
  /// so a balance read right after adding a transaction is already up to date.
  static Future<CustomerModel?> getCustomerCached(String customerID) async {
    try {
      final doc = await _db.collection('customers').doc(customerID)
          .get(const GetOptions(source: Source.cache));
      if (doc.exists) return CustomerModel.fromFirestore(doc);
    } catch (_) {}
    return getCustomerById(customerID);
  }

  static Future<CustomerModel?> getCustomerById(String customerID) async {
    try {
      final doc = await _db.collection('customers').doc(customerID).get();
      if (doc.exists) return CustomerModel.fromFirestore(doc);
    } catch (_) {}
    return null;
  }
  // ── UPDATE CUSTOMER DETAILS ───────────────────────────
  static Future<void> updateCustomer({
    required String customerID,
    required String name,
    required String phone,
  }) async {
    _db.collection('customers').doc(customerID).update({
      'name': name,
      'phone': phone,
    }).catchError((_) {});
  }

  // ── MARK ALL PAID ─────────────────────────────────────
  // Records a payment transaction equal to the outstanding balance,
  // bringing the customer's credit to zero.
  /// Returns the new payment's ID (null if there was nothing to clear).
  static Future<String?> markAllPaid({
    required String customerID,
    required String ownerID,
    required double currentBalance,
    String notes = 'All paid — balance cleared', // pass a translated note
    bool receiptPending = false, // a WhatsApp receipt is wanted but not sent yet
  }) async {
    if (currentBalance <= 0) return null;
    final batch = _db.batch();
    // Add a "full payment" transaction
    final txRef = _db.collection('transactions').doc();
    batch.set(txRef, {
      'customerID': customerID,
      'ownerID': ownerID,
      'amount': currentBalance,
      'type': 'payment',
      'notes': notes,
      'date': Timestamp.fromDate(DateTime.now()),
      'createdAt': FieldValue.serverTimestamp(),
      'receiptSent': false,
      'receiptPending': receiptPending,
    });
    // Zero out the customer balance
    batch.update(_db.collection('customers').doc(customerID), {
      'totalCredit': 0.0,
    });
    // Increment transaction count
    batch.update(_db.collection('users').doc(ownerID), {
      'transactionsCount': FieldValue.increment(1),
    });
    batch.commit().catchError((_) {});
    return txRef.id;
  }
  // ── DEBT REMINDERS ───────────────────────────────────
  static Future<void> updateReminderSent(String customerID) async {
    _db.collection('customers').doc(customerID)
        .update({'lastReminderSentAt': FieldValue.serverTimestamp()})
        .catchError((_) {});
  }

  static Future<void> setAutoReminders(String ownerUID, bool enabled) async {
    _db.collection('users').doc(ownerUID)
        .update({'autoRemindersEnabled': enabled})
        .catchError((_) {});
  }

  // ── DELETE CUSTOMER (only if balance is zero) ─────────
  static Future<void> deleteCustomer({
    required String customerID,
    required String ownerID,
  }) async {
    final batch = _db.batch();
    // Delete customer doc
    batch.delete(_db.collection('customers').doc(customerID));
    // Decrement customer count
    batch.update(_db.collection('users').doc(ownerID), {
      'customersCount': FieldValue.increment(-1),
    });
    batch.commit().catchError((_) {});

    // Delete all transactions for this customer in background
    _db.collection('transactions')
        .where('customerID', isEqualTo: customerID)
        // Security rules only allow reading your own records: without this
        // filter the server rejects the live query, so new credits/receipt
        // updates stopped appearing until the page was reopened.
        .where('ownerID', isEqualTo: currentUserId)
        .get()
        .then((snap) {
      final b = _db.batch();
      for (final doc in snap.docs) { b.delete(doc.reference); }
      b.commit().catchError((_) {});
    }).catchError((_) {});
  }
}