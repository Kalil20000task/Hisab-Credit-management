// lib/services/app_config_service.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Live copy of `config/app` (trial length), edited from the hsab-admin Settings page.
/// Firestore's offline cache keeps the last values available without internet.
class AppConfigProvider extends ChangeNotifier {
  static const int defaultTrialDays = 30;

  int trialDays = defaultTrialDays;
  // App updates (set in hsab-admin → Settings → App updates). Version codes are
  // the build number after "+" in pubspec.yaml, e.g. 1.1.0+10 → 10.
  int latestVersionCode = 0; // newer than this device → "Update available"
  int minVersionCode = 0;    // older than this → update is required
  bool _loaded = false;
  bool get loaded => _loaded;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot>? _configSub;

  AppConfigProvider() {
    // config/app is only readable when signed in, so (re)subscribe per session
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _configSub?.cancel();
      _configSub = null;
      if (user == null) return;
      _configSub = FirebaseFirestore.instance
          .collection('config')
          .doc('app')
          .snapshots()
          .listen(_apply, onError: (_) {});
    });
  }

  void _apply(DocumentSnapshot doc) {
    final d = (doc.data() as Map<String, dynamic>?) ?? {};
    final days = (d['trialDays'] as num?)?.toInt() ?? 0;
    trialDays = days > 0 ? days : defaultTrialDays;
    latestVersionCode = (d['latestVersionCode'] as num?)?.toInt() ?? 0;
    minVersionCode = (d['minVersionCode'] as num?)?.toInt() ?? 0;
    _loaded = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _configSub?.cancel();
    super.dispose();
  }
}
