// lib/services/connectivity_service.dart
import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

class ConnectivityService {
  /// Instant check (no network round-trip): is Wi-Fi or mobile data on at all?
  static Future<bool> hasNetwork() async {
    if (kIsWeb) return true;
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return true;
    }
  }

  /// True only when the internet is actually reachable — being on Wi-Fi or
  /// mobile data with no bundle/signal is reported as offline.
  static Future<bool> hasInternet() async {
    if (kIsWeb) return true;
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.every((r) => r == ConnectivityResult.none)) return false;
      final lookup = await InternetAddress.lookup('web.whatsapp.com')
          .timeout(const Duration(seconds: 3));
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
