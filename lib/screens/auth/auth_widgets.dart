// lib/screens/auth/auth_widgets.dart
// Pieces shared by the Welcome, Sign up and Log in screens.
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/firebase_service.dart';
import '../../services/local_cache_service.dart';
import '../../utils/app_state.dart';
import '../../utils/app_theme.dart';

// ── After a successful Firebase sign-in ───────────────────
/// Finishes sign-in, then closes the auth screens: the AuthGate underneath
/// (the app's root) shows Onboarding / Dashboard / Admin from the user's
/// profile. Opening those screens here as well created duplicate dashboards.
/// With [createIfMissing]
/// (sign-up, or Google on either screen) a first-time user gets an account;
/// otherwise a missing profile is an error. Returns a translation key for the
/// error to show, or null when it navigated.
Future<String?> completeSignIn(BuildContext context, User firebaseUser,
    {required bool createIfMissing}) async {
  var user = await FirebaseService.getUserById(firebaseUser.uid);
  if (!context.mounted) return null;

  if (user == null) {
    if (!createIfMissing) {
      await FirebaseService.logout();
      return 'err_no_account';
    }
    await FirebaseService.createUserDocument(
      uid: firebaseUser.uid,
      name: firebaseUser.displayName ?? '',
      email: firebaseUser.email ?? '',
    );
    if (!context.mounted) return null;
    Navigator.of(context).popUntil((r) => r.isFirst);
    return null;
  }

  if (user.status == 'disabled') {
    await FirebaseService.logout();
    return 'err_disabled';
  }
  await LocalCacheService.saveUser(user);
  FirebaseService.updateLastActive(firebaseUser.uid);
  if (!context.mounted) return null;
  Navigator.of(context).popUntil((r) => r.isFirst);
  return null;
}

/// Maps Firebase auth errors to translation keys.
String authErrorKey(Object e) {
  if (e is FirebaseAuthException) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
        return 'err_wrong_login';
      case 'invalid-email':
        return 'err_email';
      case 'email-already-in-use':
      case 'account-exists-with-different-credential':
        return 'err_email_in_use';
      case 'weak-password':
        return 'err_password_weak';
      case 'too-many-requests':
        return 'err_too_many';
      case 'network-request-failed':
        return 'err_no_internet';
    }
    return 'err_generic';
  }
  return 'err_no_internet';
}

// ── Remembered email (pre-fills Log in) ───────────────────
const _kLastEmail = 'last_login_email';

Future<void> rememberEmail(String email) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastEmail, email.trim());
  } catch (_) {}
}

Future<String> lastEmail() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLastEmail) ?? '';
  } catch (_) {
    return '';
  }
}

// ── Passwords ─────────────────────────────────────────────
final _rng = Random.secure();

/// Strong but easy-to-read password, e.g. "Kabelo-4829-Tamiru".
/// No look-alike characters (0/O, 1/l/I).
String generatePassword() {
  const consonants = 'bdfghkmnprstvz';
  const vowels = 'aeiou';
  String word(int syllables) {
    final b = StringBuffer();
    for (var i = 0; i < syllables; i++) {
      b.write(consonants[_rng.nextInt(consonants.length)]);
      b.write(vowels[_rng.nextInt(vowels.length)]);
    }
    final w = b.toString();
    return w[0].toUpperCase() + w.substring(1);
  }
  final digits = List.generate(4, (_) => '23456789'[_rng.nextInt(8)]).join();
  return '${word(3)}-$digits-${word(3)}';
}

/// 0 = too weak, 1 = good, 2 = strong
int passwordStrength(String p) {
  final hasLetter = RegExp(r'[A-Za-z]').hasMatch(p);
  final hasDigit = RegExp(r'\d').hasMatch(p);
  if (p.length < 8 || !hasLetter || !hasDigit) return 0;
  final hasUpper = RegExp(r'[A-Z]').hasMatch(p);
  final hasLower = RegExp(r'[a-z]').hasMatch(p);
  final hasSymbol = RegExp(r'[^A-Za-z0-9]').hasMatch(p);
  return (p.length >= 12 && hasUpper && hasLower) || (hasSymbol && p.length >= 10) ? 2 : 1;
}

class PasswordStrengthBar extends StatelessWidget {
  final String password;
  const PasswordStrengthBar({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final s = passwordStrength(password);
    final (color, label) = switch (s) {
      0 => (AppTheme.danger, lang.t('pw_weak')),
      1 => (AppTheme.warning, lang.t('pw_ok')),
      _ => (AppTheme.accent, lang.t('pw_strong')),
    };
    return Row(children: [
      for (var i = 0; i < 3; i++)
        Expanded(child: Container(
          height: 5,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            color: password.isEmpty || i > s ? Colors.grey.withValues(alpha: 0.25) : color,
            borderRadius: BorderRadius.circular(3),
          ),
        )),
      const SizedBox(width: 6),
      SizedBox(
        width: 56,
        child: Text(password.isEmpty ? '' : label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      ),
    ]);
  }
}

// ── Buttons & messages ────────────────────────────────────
/// The big, obvious "continue with Google" button.
class GoogleAuthButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;
  const GoogleAuthButton({super.key, required this.label, this.loading = false, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1F1F1F),
          disabledBackgroundColor: Colors.white,
          elevation: 2,
          side: const BorderSide(color: Color(0xFFDADCE0)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: loading
            ? const SizedBox(width: 24, height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF4285F4)))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const _GoogleG(),
                const SizedBox(width: 12),
                Flexible(child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
              ]),
      ),
    );
  }
}

class _GoogleG extends StatelessWidget {
  const _GoogleG();
  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (r) => const SweepGradient(colors: [
          Color(0xFF4285F4), Color(0xFF34A853), Color(0xFFFBBC05), Color(0xFFEA4335), Color(0xFF4285F4),
        ]).createShader(r),
        child: const Text('G', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
      );
}

/// Low-emphasis underlined link, e.g. "Sign up with email and password instead".
class UnderlinedLink extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData? icon;
  const UnderlinedLink({super.key, required this.text, this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 18, color: color), const SizedBox(width: 6)],
          Flexible(child: Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14, color: color, fontWeight: FontWeight.w500,
                decoration: TextDecoration.underline, decorationColor: color,
              ))),
        ]),
      ),
    );
  }
}

class AuthErrorBox extends StatelessWidget {
  final String message;
  final Widget? action;
  const AuthErrorBox({super.key, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.error_outline, color: AppTheme.danger, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: AppTheme.danger, fontSize: 13))),
        ]),
        if (action != null) ...[const SizedBox(height: 6), action!],
      ]),
    );
  }
}
