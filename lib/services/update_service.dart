// lib/services/update_service.dart
// Makes sure users actually get new versions, instead of relying on Play's
// background auto-update (which can take days, or be switched off).
//
// On each app start (once per launch):
//  1. Below the minimum version set in hsab-admin → update is required:
//     Play's full-screen update, or a dialog that can't be dismissed.
//  2. Google Play has a newer version → download it in the background,
//     then offer "Restart" to install it.
//  3. hsab-admin says a newer version exists but Play doesn't report it yet
//     (Play's cache lags behind) → "Update available" dialog, max once a day.
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/app_state.dart';
import '../utils/app_theme.dart';
import 'app_config_service.dart';
import 'firebase_service.dart';

class UpdateService {
  static bool _checkedThisLaunch = false;
  static const _kLastPrompt = 'update_prompt_last';

  static Future<void> checkForUpdate(BuildContext context) async {
    if (_checkedThisLaunch || kIsWeb || !Platform.isAndroid) return;
    _checkedThisLaunch = true;

    final info = await PackageInfo.fromPlatform();
    final current = int.tryParse(info.buildNumber) ?? 0;
    _reportVersion(info);

    if (!context.mounted) return;
    final config = context.read<AppConfigProvider>();
    // Give the admin settings a moment to arrive (they're cached offline)
    for (var i = 0; i < 10 && !config.loaded; i++) {
      await Future.delayed(const Duration(milliseconds: 500));
    }

    // Ask Google Play (only works for installs from the Play Store)
    AppUpdateInfo? play;
    try {
      play = await InAppUpdate.checkForUpdate().timeout(const Duration(seconds: 8));
    } catch (_) {}
    final playHasUpdate = play?.updateAvailability == UpdateAvailability.updateAvailable;
    if (!context.mounted) return;

    // 1. Required update
    if (config.minVersionCode > current) {
      if (playHasUpdate && (play?.immediateUpdateAllowed ?? false)) {
        try {
          final r = await InAppUpdate.performImmediateUpdate();
          if (r == AppUpdateResult.success) return;
        } catch (_) {}
      }
      if (context.mounted) _showRequiredDialog(context, info.packageName);
      return;
    }

    // 2. Play has it → background download, then "Restart"
    if (playHasUpdate && (play?.flexibleUpdateAllowed ?? false)) {
      try {
        final r = await InAppUpdate.startFlexibleUpdate();
        if (r == AppUpdateResult.success && context.mounted) _showRestartSnack(context);
      } catch (_) {}
      return; // declined: Play will ask again later
    }

    // 3. Admin says there's a newer version, Play hasn't caught up
    if (config.latestVersionCode > current && await _shouldPrompt(config.latestVersionCode)) {
      if (context.mounted) _showAvailableDialog(context, info.packageName);
    }
  }

  /// Saves the installed version on the user's profile, so the admin panel
  /// can show who is still on an old version.
  static void _reportVersion(PackageInfo info) {
    final uid = FirebaseService.currentUserId;
    if (uid == null) return;
    FirebaseService.reportAppVersion(uid, '${info.version} (${info.buildNumber})',
        int.tryParse(info.buildNumber) ?? 0);
  }

  // Once per day per version, so it's a reminder, not nagging
  static Future<bool> _shouldPrompt(int version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final key = '$version@$today';
      if (prefs.getString(_kLastPrompt) == key) return false;
      await prefs.setString(_kLastPrompt, key);
      return true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> openStore(String packageName) async {
    final market = Uri.parse('market://details?id=$packageName');
    final web = Uri.parse('https://play.google.com/store/apps/details?id=$packageName');
    try {
      if (await launchUrl(market, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    await launchUrl(web, mode: LaunchMode.externalApplication);
  }

  static void _showRestartSnack(BuildContext context) {
    final lang = context.read<LangProvider>();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(lang.t('update_downloaded')),
      duration: const Duration(days: 1), // stays until they tap Restart
      action: SnackBarAction(
        label: lang.t('update_restart'),
        textColor: AppTheme.brandBright,
        onPressed: () => InAppUpdate.completeFlexibleUpdate(),
      ),
    ));
  }

  static void _showAvailableDialog(BuildContext context, String packageName) {
    final lang = context.read<LangProvider>();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.system_update_rounded, color: AppTheme.primary, size: 40),
      title: Text(lang.t('update_available_title')),
      content: Text(lang.t('update_available_msg')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(lang.t('update_later'))),
        ElevatedButton(
          onPressed: () { Navigator.pop(ctx); openStore(packageName); },
          child: Text(lang.t('update_now')),
        ),
      ],
    ));
  }

  static void _showRequiredDialog(BuildContext context, String packageName) {
    final lang = context.read<LangProvider>();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false, // can't be closed with Back
        child: AlertDialog(
          icon: const Icon(Icons.system_update_rounded, color: AppTheme.danger, size: 40),
          title: Text(lang.t('update_required_title')),
          content: Text(lang.t('update_required_msg')),
          actions: [
            ElevatedButton(
              onPressed: () => openStore(packageName), // dialog stays until updated
              child: Text(lang.t('update_now')),
            ),
          ],
        ),
      ),
    );
  }
}
