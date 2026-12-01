// lib/screens/auth/welcome_screen.dart
// First screen for signed-out users: one clear choice — "I'm new" or
// "I have an account". Background: assets/images/welcome_bg.jpg if added,
// otherwise a drawn scene of the app's credit book.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../utils/app_state.dart';
import '../../utils/app_theme.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const _green = AppTheme.brandBright;
  static const _dark = Color(0xFF2B3138);

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangProvider>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // white status-bar icons on the dark scene
      child: Scaffold(
      backgroundColor: AppTheme.primaryDark,
      body: Stack(fit: StackFit.expand, children: [
        // Background photo (optional asset) or drawn scene
        Image.asset(
          'assets/images/welcome_bg.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const _CreditBookScene(),
        ),
        // Darken the bottom so the text and buttons stay readable
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.45, 1.0],
              colors: [Color(0x33000000), Color(0x00000000), Color(0xE6000000)],
            ),
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        // Fill the screen when there is room (buttons at the
                        // bottom), scroll instead of overflowing when there
                        // isn't; stay phone-width on tablets.
                        constraints: BoxConstraints(
                            minHeight: viewport.maxHeight, maxWidth: 520),
                        child: IntrinsicHeight(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                            child: Column(children: [
                              _LanguageSwitch(
                                  selected: lang.lang,
                                  onSelected: lang.setLang),
                              const Spacer(),
                              // Brand pill
                              Container(
                                padding: const EdgeInsets.fromLTRB(6, 6, 18, 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(40),
                                  border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.35)),
                                ),
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ClipOval(
                                          child: Image.asset(
                                              'assets/images/hisab_icon.png',
                                              width: 40,
                                              height: 40)),
                                      const SizedBox(width: 10),
                                      const Text('Hisab',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 24,
                                              fontWeight: FontWeight.w800)),
                                    ]),
                              ),
                              const SizedBox(height: 20),
                              Text(lang.t('welcome_title'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      height: 1.15,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 10),
                              Text(lang.t('welcome_sub'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      fontSize: 15,
                                      height: 1.35)),
                              const SizedBox(height: 28),
                              Row(children: [
                                Expanded(
                                    child: _BigChoice(
                                  title: lang.t('login_btn'),
                                  subtitle: lang.t('login_btn_sub'),
                                  background: _dark,
                                  foreground: Colors.white,
                                  onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => const LoginScreen())),
                                )),
                                const SizedBox(width: 12),
                                Expanded(
                                    child: _BigChoice(
                                  title: lang.t('signup_btn'),
                                  subtitle: lang.t('signup_btn_sub'),
                                  background: _green,
                                  foreground: const Color(0xFF06261A),
                                  onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const RegisterScreen())),
                                )),
                              ]),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  )),
        ),
      ]),
    ));
  }
}

/// Pill-shaped button with a plain-language hint under the label,
/// so "Log in" vs "Sign up" is never confusing.
class _BigChoice extends StatelessWidget {
  final String title, subtitle;
  final Color background, foreground;
  final VoidCallback onTap;
  const _BigChoice(
      {required this.title,
      required this.subtitle,
      required this.background,
      required this.foreground,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(40),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: foreground,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: foreground.withValues(alpha: 0.75), fontSize: 12)),
          ]),
        ),
      ),
    );
  }
}

class _LanguageSwitch extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;
  const _LanguageSwitch({required this.selected, required this.onSelected});

  static const _langs = [
    ('en', 'English'),
    ('ti', 'ትግርኛ'),
    ('am', 'አማርኛ'),
    ('pt', 'Português')
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(30),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final (code, name) in _langs)
            GestureDetector(
              onTap: () => onSelected(code),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: selected == code
                      ? const Color(0xFF2B3138)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Text(name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selected == code
                          ? Colors.white
                          : const Color(0xFF2B3138),
                    )),
              ),
            ),
        ]),
      ),
    );
  }
}

// ── Drawn background: the app's credit book, floating over a green scene ──
class _CreditBookScene extends StatelessWidget {
  const _CreditBookScene();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F5C43), AppTheme.primaryDark, Color(0xFF062219)],
        ),
      ),
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth, h = c.maxHeight;
        return Stack(children: [
          // Soft light blobs
          Positioned(
              left: -w * 0.3,
              top: h * 0.08,
              child: _Blob(
                  size: w * 0.9,
                  color: AppTheme.brandBright.withValues(alpha: 0.18))),
          Positioned(
              right: -w * 0.35,
              top: h * 0.32,
              child: _Blob(
                  size: w * 0.8,
                  color: const Color(0xFFF4B400).withValues(alpha: 0.10))),
          // Ledger card
          Positioned(
              left: w * 0.08,
              top: h * 0.14,
              width: w * 0.68,
              child:
                  Transform.rotate(angle: -0.06, child: const _LedgerCard())),
          // WhatsApp receipt bubble
          Positioned(
              right: w * 0.06,
              top: h * 0.38,
              width: w * 0.58,
              child:
                  Transform.rotate(angle: 0.05, child: const _ReceiptBubble())),
        ]);
      }),
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  const _Blob({required this.size, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );
}

class _LedgerCard extends StatelessWidget {
  const _LedgerCard();

  @override
  Widget build(BuildContext context) {
    Widget row(String initial, String name, String amount, Color color) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            CircleAvatar(
                radius: 14,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Text(initial,
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.bold))),
            const SizedBox(width: 10),
            Expanded(
                child: Text(name,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF263238)))),
            Text(amount,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w800, color: color)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 10))
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(children: [
              Icon(Icons.storefront_rounded, color: AppTheme.primary, size: 20),
              SizedBox(width: 6),
              Flexible(
                  child: Text('Credit book',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Color(0xFF263238)))),
            ]),
            const SizedBox(height: 8),
            row('A', 'Amina', '12,000', AppTheme.danger),
            row('Y', 'Yonas', '4,500', AppTheme.danger),
            row('J', 'Joseph', 'Paid ✓', AppTheme.accent),
          ]),
    );
  }
}

class _ReceiptBubble extends StatelessWidget {
  const _ReceiptBubble();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: const BoxDecoration(
        color: Color(0xFFDCF8C6),
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(4),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(18)),
        boxShadow: [
          BoxShadow(
              color: Color(0x55000000), blurRadius: 20, offset: Offset(0, 8))
        ],
      ),
      child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🧾 Receipt',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: Color(0xFF1B5E20))),
            SizedBox(height: 4),
            Text('2kg Sugar — 5,000',
                style: TextStyle(fontSize: 12, color: Color(0xFF263238))),
            Text('Balance: 12,000',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF263238))),
            SizedBox(height: 4),
            Align(
                alignment: Alignment.bottomRight,
                child: Text('09:12 ✓✓',
                    style: TextStyle(fontSize: 10, color: Color(0xFF34B7F1)))),
          ]),
    );
  }
}
