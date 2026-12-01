// Layout tests: renders the screens that don't need Firebase on small phones,
// normal phones, tablets and landscape, with normal and large text, in every
// language. Any overflow (the yellow/black stripes) fails the test.
//
// Run: flutter test test/responsive_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kreditapp/screens/auth/welcome_screen.dart';
import 'package:kreditapp/screens/auth/login_screen.dart';
import 'package:kreditapp/screens/auth/register_screen.dart';
import 'package:kreditapp/screens/auth/onboarding_screen.dart';
import 'package:kreditapp/screens/shared/help_screen.dart';
import 'package:kreditapp/utils/app_state.dart';
import 'package:kreditapp/utils/app_theme.dart';

const sizes = <String, Size>{
  'small phone 320x568': Size(320, 568),
  'phone 360x800': Size(360, 800),
  'large phone 412x915': Size(412, 915),
  'phone landscape 800x360': Size(800, 360),
  '7in tablet 600x960': Size(600, 960),
  '10in tablet 800x1280': Size(800, 1280),
  'tablet landscape 1280x800': Size(1280, 800),
};
const textScales = [1.0, 1.3];
const langs = ['en', 'ti', 'am', 'pt'];

/// Theme like AppTheme but without Google Fonts (tests can't download fonts).
ThemeData testTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppTheme.primary, primary: AppTheme.primary),
      scaffoldBackgroundColor: AppTheme.background,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
      ),
      inputDecorationTheme: const InputDecorationTheme(filled: true, border: OutlineInputBorder()),
    );

Future<void> pumpScreen(WidgetTester tester, Widget screen,
    {required Size size, required double textScale, required String lang}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final langProvider = LangProvider();
  await langProvider.setLang(lang);
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<LangProvider>.value(value: langProvider),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: MaterialApp(
      theme: testTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: screen,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final screens = <String, (Widget Function(), Future<void> Function(WidgetTester)?)>{
    'Welcome': (() => const WelcomeScreen(), null),
    // Open the email form too — it's the tallest state of these screens
    'Login (email form open)': (() => const LoginScreen(), (t) async {
      await t.tap(find.byIcon(Icons.mail_outline));
      await t.pumpAndSettle();
    }),
    'Sign up (email form open)': (() => const RegisterScreen(), (t) async {
      await t.tap(find.byIcon(Icons.mail_outline));
      await t.pumpAndSettle();
    }),
    'Onboarding': (() => const OnboardingScreen(), null),
    'Help & FAQ (first answer open)': (() => const HelpScreen(), (t) async {
      await t.tap(find.byType(ExpansionTile).first);
      await t.pumpAndSettle();
    }),
  };

  for (final MapEntry(key: screenName, value: (build, interact)) in screens.entries) {
    group(screenName, () {
      for (final MapEntry(key: sizeName, value: size) in sizes.entries) {
        for (final scale in textScales) {
          for (final lang in langs) {
            testWidgets('$sizeName · text ${scale}x · $lang', (tester) async {
              await pumpScreen(tester, build(), size: size, textScale: scale, lang: lang);
              if (interact != null) await interact(tester);
              // Any overflow during layout is reported by the framework and fails the test
            });
          }
        }
      }
    });
  }
}
