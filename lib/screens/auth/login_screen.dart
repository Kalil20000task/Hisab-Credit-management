// lib/screens/auth/login_screen.dart
// Log in: Google is the main, obvious option. Email + password is a small
// link that opens the form on this same page (pre-filled by the phone's
// password manager when the user saved it at sign-up).
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../services/firebase_service.dart';
import '../../utils/app_state.dart';
import '../../utils/app_theme.dart';
import 'auth_widgets.dart';
import '../../widgets/common_widgets.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _showEmailForm = false;
  // After the first submit, errors update live as the user fixes the fields
  bool _submitted = false;
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscure = true;
  String _errorKey = '';

  @override
  void initState() {
    super.initState();
    // Pre-fill the email used last time on this phone
    lastEmail().then((e) {
      if (mounted && e.isNotEmpty && _emailCtrl.text.isEmpty) _emailCtrl.text = e;
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _goToSignUp() => Navigator.pushReplacement(
      context, MaterialPageRoute(builder: (_) => const RegisterScreen()));

  void _showForgotPasswordSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ForgotPasswordSheet(prefillEmail: _emailCtrl.text.trim()),
    );
  }

  Future<void> _emailLogin() async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _errorKey = ''; });
    try {
      final email = _emailCtrl.text.trim();
      final cred = await FirebaseService.login(email, _passCtrl.text);
      TextInput.finishAutofillContext(shouldSave: true);
      await rememberEmail(email);
      if (!mounted) return;
      final err = await completeSignIn(context, cred.user!, createIfMissing: false);
      if (mounted && err != null) setState(() => _errorKey = err);
    } catch (e) {
      if (mounted) setState(() => _errorKey = authErrorKey(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _googleLogin() async {
    setState(() { _googleLoading = true; _errorKey = ''; });
    try {
      final cred = await FirebaseService.signInWithGoogle();
      if (cred == null || !mounted) return; // cancelled
      // A first-time Google user simply gets an account — no "sign up first" dead end
      final err = await completeSignIn(context, cred.user!, createIfMissing: true);
      if (mounted && err != null) setState(() => _errorKey = err);
    } catch (e) {
      if (mounted) setState(() => _errorKey = authErrorKey(e));
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    final cs = Theme.of(context).colorScheme;
    final busy = _loading || _googleLoading;
    final wrongLogin = _errorKey == 'err_wrong_login' || _errorKey == 'err_too_many';

    return Scaffold(
      // Light page: dark back arrow + dark status-bar icons (the app-wide bar
      // style is white-on-green, which would be invisible here)
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: cs.onSurface,
        iconTheme: IconThemeData(color: cs.onSurface),
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      body: ReadableWidth(child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(lang.t('login_title'),
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: cs.onSurface)),
            const SizedBox(height: 8),
            Text(lang.t('login_sub'), style: TextStyle(fontSize: 15, color: cs.onSurfaceVariant)),
            const SizedBox(height: 32),

            if (_errorKey.isNotEmpty)
              AuthErrorBox(
                message: lang.t(_errorKey),
                action: wrongLogin
                    ? UnderlinedLink(text: lang.t('forgot_password'), onTap: _showForgotPasswordSheet)
                    : _errorKey == 'err_no_account'
                        ? UnderlinedLink(text: lang.t('signup_btn'), onTap: _goToSignUp)
                        : null,
              ),

            // ── Main option: Google ──
            GoogleAuthButton(
              label: lang.t('login_google'),
              loading: _googleLoading,
              onPressed: busy ? null : _googleLogin,
            ),
            const SizedBox(height: 20),

            // ── Secondary option: email + password (opens below) ──
            Center(
              child: UnderlinedLink(
                text: lang.t('login_email_link'),
                icon: _showEmailForm ? Icons.expand_less : Icons.mail_outline,
                onTap: busy ? null : () => setState(() => _showEmailForm = !_showEmailForm),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: !_showEmailForm
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: AutofillGroup(
                        child: Form(
                          key: _formKey,
                          autovalidateMode: _submitted
                              ? AutovalidateMode.always
                              : AutovalidateMode.disabled,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            TextFormField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              autofillHints: const [AutofillHints.email, AutofillHints.username],
                              enabled: !busy,
                              decoration: InputDecoration(
                                labelText: lang.t('email_label'),
                                prefixIcon: const Icon(Icons.email_outlined)),
                              validator: (v) => (v == null || !v.contains('@'))
                                  ? lang.t('err_email') : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passCtrl,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              enabled: !busy,
                              onFieldSubmitted: (_) => _emailLogin(),
                              decoration: InputDecoration(
                                labelText: lang.t('password_label'),
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? lang.t('err_enter_password') : null,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: busy ? null : _showForgotPasswordSheet,
                                child: Text(lang.t('forgot_password')),
                              ),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 50,
                              child: OutlinedButton(
                                onPressed: busy ? null : _emailLogin,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.primary,
                                  side: const BorderSide(color: AppTheme.primary),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                                child: _loading
                                    ? const SizedBox(width: 22, height: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2.5))
                                    : Text(lang.t('login_submit'),
                                        style: const TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
            ),

            const SizedBox(height: 28),
            // Wrap (not Row) so it never overflows on narrow screens / large text
            Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(lang.t('new_here_q'), style: TextStyle(color: cs.onSurfaceVariant)),
              TextButton(
                onPressed: busy ? null : _goToSignUp,
                child: Text(lang.t('signup_btn'), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ]),
          ]),
        ),
      )),
    );
  }
}

// ── FORGOT PASSWORD SHEET ─────────────────────────────────
class _ForgotPasswordSheet extends StatefulWidget {
  final String prefillEmail;
  const _ForgotPasswordSheet({required this.prefillEmail});
  @override
  State<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<_ForgotPasswordSheet> {
  late final TextEditingController _emailCtrl;
  final _formKey = GlobalKey<FormState>();
  bool _sending = false;
  bool _sent = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.prefillEmail);
  }

  @override
  void dispose() { _emailCtrl.dispose(); super.dispose(); }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _sending = true; _error = ''; });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _emailCtrl.text.trim(),
      );
      if (mounted) setState(() => _sent = true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      switch (e.code) {
        case 'user-not-found':
          setState(() => _error = 'No account found with this email.');
        case 'invalid-email':
          setState(() => _error = 'Enter a valid email address.');
        case 'network-request-failed':
          setState(() => _error = 'No internet connection.');
        default:
          setState(() => _error = 'Failed to send email. Try again.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
            decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          const Icon(Icons.lock_reset_rounded, color: AppTheme.primary, size: 40),
          const SizedBox(height: 12),
          const Text('Reset Password',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),

          if (!_sent) ...[
            Text('Enter your email and we\'ll send you a link to reset your password.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
            const SizedBox(height: 24),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                autofocus: widget.prefillEmail.isEmpty,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Enter a valid email' : null,
              ),
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
                ),
                child: Text(_error,
                  style: const TextStyle(color: AppTheme.danger, fontSize: 13)),
              ),
            ],
            const SizedBox(height: 20),
            _sending
                ? const SizedBox(height: 48,
                    child: Center(child: CircularProgressIndicator(color: AppTheme.primary)))
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _send,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Send Reset Link'),
                    ),
                  ),
          ] else ...[
            // ── Success state ──────────────────────────
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.accent.withValues(alpha: 0.3)),
              ),
              child: Column(children: [
                const Icon(Icons.mark_email_read_outlined, color: AppTheme.accent, size: 36),
                const SizedBox(height: 10),
                Text('Email sent to\n${_emailCtrl.text.trim()}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: cs.onSurface)),
                const SizedBox(height: 8),
                Text(
                  'Open your email and tap the reset link. '
                  'Then come back here and sign in with your new password.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.warning.withValues(alpha: 0.4)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.warning_amber_rounded, color: AppTheme.warning, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Can\'t find it? Check your Spam or Junk folder — Firebase emails sometimes land there.',
                        style: TextStyle(fontSize: 11, color: AppTheme.warning, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to Sign In'),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}
