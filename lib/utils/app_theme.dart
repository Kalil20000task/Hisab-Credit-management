// lib/utils/app_theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand palette — the deep greens of the Welcome screen, used app-wide.
  static const Color primary = Color(0xFF13875F);      // buttons, links, highlights (readable on light and dark)
  static const Color primaryDark = Color(0xFF0B3D2E);  // app bars, welcome background
  static const Color brandBright = Color(0xFF1DB954);  // big call-to-action (Sign up)
  // Meaning colours (kept distinct from the brand): paid / owed / attention
  static const Color accent = Color(0xFF22A55A);       // payments, paid, positive
  static const Color danger = Color(0xFFE5483B);       // credit, owed, errors
  static const Color warning = Color(0xFF9A6200);     // dark amber: white text on it stays readable
  static const Color background = Color(0xFFF2F6F4);   // soft green-tinted white
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF16241E);
  static const Color textGray = Color(0xFF6B7A73);
  static const Color divider = Color(0xFFDDE5E1);
  static const Color mtnYellow = Color(0xFFFFCC00);
  static const Color airtelRed = Color(0xFFE4002B);

  // ── LIGHT THEME ───────────────────────────────────────
  static ThemeData get light => _build(Brightness.light);

  // ── DARK THEME ────────────────────────────────────────
  static ThemeData get dark => _build(Brightness.dark);

  // Keep for backward compat
  static ThemeData get theme => light;

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    // Dark mode uses green-black tones so it still feels like the same app
    final bg = isDark ? const Color(0xFF0A1410) : background;
    final card = isDark ? const Color(0xFF13201B) : cardBg;
    final txtDark = isDark ? Colors.white : textDark;
    final txtGray = isDark ? const Color(0xFF9DB0A7) : textGray;
    final div = isDark ? const Color(0xFF22322B) : divider;
    final inputFill = isDark ? const Color(0xFF13201B) : Colors.white;
    // Lighter green so text/buttons stay readable on dark backgrounds
    final brand = isDark ? const Color(0xFF3FBF86) : primary;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
        primary: brand,
        secondary: accent,
        surface: card,
        background: bg,
      ),
      scaffoldBackgroundColor: bg,
      textTheme: GoogleFonts.poppinsTextTheme(
        isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? const Color(0xFF0E1A15) : primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.poppins(
            color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          textStyle: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: div)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: div)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: brand, width: 2)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(color: txtGray),
        hintStyle: TextStyle(color: txtGray),
      ),
      cardColor: card,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF0E1A15) : Colors.white,
        indicatorColor: brand.withValues(alpha: 0.15),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: isDark ? const Color(0xFF1E2E27) : primaryDark,
      ),
      dividerColor: div,
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: brand),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: brand,
        foregroundColor: Colors.white,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: brand),
      chipTheme: ChipThemeData(
        selectedColor: brand,
        side: BorderSide(color: div),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? brand : Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? brand.withValues(alpha: 0.5) : div),
      ),
    );
  }
}

class AppRoutes {
  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String customerList = '/customers';
  static const String customerProfile = '/customer-profile';
  static const String addCustomer = '/add-customer';
  static const String addTransaction = '/add-transaction';
  static const String settings = '/settings';
  static const String adminDashboard = '/admin-dashboard';
  static const String adminUsers = '/admin-users';
  static const String adminUserDetail = '/admin-user-detail';
  static const String subscription = '/subscription';
  static const String welcome = '/welcome';
}

