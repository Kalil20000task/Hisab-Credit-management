// lib/utils/access_guard.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/app_config_service.dart';
import '../services/firebase_service.dart';
import '../services/local_cache_service.dart';
import 'app_state.dart';
import 'app_theme.dart';

/// Expired accounts are read-only. Call before adding customers, credits or
/// payments; shows the "activate your account" dialog and returns false if blocked.
class AccessGuard {
  static Future<bool> ensureCanWrite(BuildContext context) async {
    final trialDays = context.read<AppConfigProvider>().trialDays;
    final uid = FirebaseService.currentUserId;
    if (uid == null) return true;

    // Fresh copy when online (Firestore falls back to its cache offline),
    // then our own cache as a last resort.
    UserModel? user;
    try {
      user = await FirebaseService.getUserById(uid).timeout(const Duration(seconds: 3));
    } catch (_) {}
    user ??= await LocalCacheService.loadUser();
    // Unknown state: don't block an owner who may simply be offline
    if (user == null || user.canWrite(trialDays)) return true;

    if (context.mounted) showActivationDialog(context);
    return false;
  }

  static void showActivationDialog(BuildContext context) {
    final lang = context.read<LangProvider>();
    showDialog(context: context, builder: (dialogCtx) => AlertDialog(
      icon: const Icon(Icons.lock_clock_rounded, color: AppTheme.danger, size: 36),
      title: Text(lang.t('read_only_title')),
      content: Text(lang.t('read_only_msg')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogCtx), child: Text(lang.t('cancel'))),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(dialogCtx);
            Navigator.pushNamed(context, AppRoutes.subscription);
          },
          child: Text(lang.t('activate_now')),
        ),
      ],
    ));
  }
}
