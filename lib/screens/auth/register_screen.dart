// lib/screens/auth/register_screen.dart
// Sign up: Google is the main, obvious option. Email + password is a small
// link that opens the form on this same page.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../services/firebase_service.dart';
import '../../utils/app_state.dart';
import '../../utils/app_theme.dart';
import 'auth_widgets.dart';
import '../../widgets/common_widgets.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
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
    _passCtrl.addListener(() => setState(() {})); // live strength bar
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _goToLogin() => Navigator.pushReplacement(
      context, MaterialPageRoute(builder: (_) => const LoginScreen()));

  void _suggestPassword() {
    _passCtrl.text = generatePassword();
    setState(() => _obscure = false); // show it so they can see / note it
  }

  Future<void> _emailSignUp() async {
    setState(() => _submitted = true);
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _errorKey = ''; });
    try {
      final email = _emailCtrl.text.trim();
      final cred = await FirebaseService.register(email, _passCtrl.text);
      // Ask the phone's password manager (Google) to save these details,
      // so the user never has to remember the password.
      TextInput.finishAutofillContext(shouldSave: true);
      await rememberEmail(email);
      if (!mounted) return;
      final err = await completeSignIn(context, cred.user!, createIfMissing: true);
      if (mounted && err != null) setState(() => _errorKey = err);
    } catch (e) {
      if (mounted) setState(() => _errorKey = authErrorKey(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _googleSignUp() async {
    setState(() { _googleLoading = true; _errorKey = ''; });
    try {
      final cred = await FirebaseService.signInWithGoogle();
      if (cred == null || !mounted) return; // cancelled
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
            Text(lang.t('signup_title'),
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: cs.onSurface)),
            const SizedBox(height: 8),
            Text(lang.t('signup_sub'), style: TextStyle(fontSize: 15, color: cs.onSurfaceVariant)),
            const SizedBox(height: 32),

            if (_errorKey.isNotEmpty)
              AuthErrorBox(
                message: lang.t(_errorKey),
                action: _errorKey == 'err_email_in_use'
                    ? UnderlinedLink(text: lang.t('login_btn'), onTap: _goToLogin)
                    : null,
              ),

            // ── Main option: Google ──
            GoogleAuthButton(
              label: lang.t('signup_google'),
              loading: _googleLoading,
              onPressed: busy ? null : _googleSignUp,
            ),
            const SizedBox(height: 20),

            // ── Secondary option: email + password (opens below) ──
            Center(
              child: UnderlinedLink(
                text: lang.t('signup_email_link'),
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
                              autofillHints: const [AutofillHints.email, AutofillHints.newUsername],
                              enabled: !busy,
                              decoration: InputDecoration(
                                labelText: lang.t('email_label'),
                                prefixIcon: const Icon(Icons.email_outlined)),
                              validator: (v) => (v == null || !v.contains('@') || !v.contains('.'))
                                  ? lang.t('err_email') : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passCtrl,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.newPassword],
                              enabled: !busy,
                              onFieldSubmitted: (_) => _emailSignUp(),
                              decoration: InputDecoration(
                                labelText: lang.t('password_label'),
                                helperText: lang.t('password_rule'),
                                helperMaxLines: 2,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              validator: (v) => passwordStrength(v ?? '') == 0
                                  ? lang.t('err_password_weak') : null,
                            ),
                            const SizedBox(height: 10),
                            PasswordStrengthBar(password: _passCtrl.text),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: busy ? null : _suggestPassword,
                                icon: const Icon(Icons.auto_awesome, size: 18),
                                label: Text(lang.t('suggest_password')),
                              ),
                            ),
                            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Icon(Icons.key_rounded, size: 16, color: cs.onSurfaceVariant),
                              const SizedBox(width: 6),
                              Expanded(child: Text(lang.t('password_saved_hint'),
                                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
                            ]),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 50,
                              child: OutlinedButton(
                                onPressed: busy ? null : _emailSignUp,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.primary,
                                  side: const BorderSide(color: AppTheme.primary),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                ),
                                child: _loading
                                    ? const SizedBox(width: 22, height: 22,
                                        child: CircularProgressIndicator(strokeWidth: 2.5))
                                    : Text(lang.t('create_account_btn'),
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
              Text(lang.t('have_account_q'), style: TextStyle(color: cs.onSurfaceVariant)),
              TextButton(
                onPressed: busy ? null : _goToLogin,
                child: Text(lang.t('login_btn'), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ]),
          ]),
        ),
      )),
    );
  }
}
