// lib/services/local_cache_service.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class LocalCacheService {
  static const _keyUser = 'cached_user';
  static const _keyLoggedIn = 'is_logged_in';

  // Convert UserModel to a plain JSON-safe map (no Timestamp objects)
  static Map<String, dynamic> _toJsonSafe(UserModel user) {
    return {
      'id': user.id,
      'name': user.name,
      'email': user.email,
      'phone': user.phone,
      'shopName': user.shopName,
      'role': user.role,
      'status': user.status,
      // Store DateTime as ISO string — always JSON serializable
      'dateJoined': user.dateJoined.toIso8601String(),
      'lastActive': user.lastActive.toIso8601String(),
      'customersCount': user.customersCount,
      'transactionsCount': user.transactionsCount,
      'receiptsCount': user.receiptsCount,
      'subscriptionStatus': user.subscriptionStatus,
      'whatsappNumber': user.whatsappNumber,
      'currency': user.currency,
      'currencySymbol': user.currencySymbol,
      'onboardingDone': user.onboardingDone,
      'autoRemindersEnabled': user.autoRemindersEnabled,
      'subscriptionExpiry': user.subscriptionExpiry?.toIso8601String(),
      'trialEndsAt': user.trialEndsAt?.toIso8601String(),
    };
  }

  static Future<void> saveUser(UserModel user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonSafe = _toJsonSafe(user);
      await prefs.setString(_keyUser, jsonEncode(jsonSafe));
      await prefs.setBool(_keyLoggedIn, true);
    } catch (e) {
      // Never crash on cache save — just skip
    }
  }

  static Future<UserModel?> loadUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyUser);
      if (raw == null) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return UserModel(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        email: map['email'] ?? '',
        phone: map['phone'] ?? '',
        shopName: map['shopName'] ?? '',
        role: map['role'] ?? 'owner',
        status: map['status'] ?? 'active',
        dateJoined: DateTime.tryParse(map['dateJoined'] ?? '') ?? DateTime.now(),
        lastActive: DateTime.tryParse(map['lastActive'] ?? '') ?? DateTime.now(),
        customersCount: map['customersCount'] ?? 0,
        transactionsCount: map['transactionsCount'] ?? 0,
        receiptsCount: map['receiptsCount'] ?? 0,
        subscriptionStatus: map['subscriptionStatus'] ?? 'free',
        whatsappNumber: map['whatsappNumber'] ?? '',
        currency: map['currency'] ?? 'UGX',
        currencySymbol: map['currencySymbol'] ?? 'UGX',
        onboardingDone: map['onboardingDone'] ?? false,
        autoRemindersEnabled: map['autoRemindersEnabled'] ?? true,
        subscriptionExpiry: DateTime.tryParse(map['subscriptionExpiry'] ?? ''),
        trialEndsAt: DateTime.tryParse(map['trialEndsAt'] ?? ''),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUser);
    await prefs.setBool(_keyLoggedIn, false);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLoggedIn) ?? false;
  }

  static Future<bool> isTutorialShown() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('tutorial_shown') ?? false;
  }

  static Future<void> setTutorialShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tutorial_shown', true);
  }
}
