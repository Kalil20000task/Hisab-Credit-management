// lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'utils/app_theme.dart';
import 'utils/app_state.dart';
import 'models/models.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/onboarding_screen.dart';
import 'screens/owner/dashboard_screen.dart';
import 'screens/owner/customer_screens.dart';
import 'screens/owner/add_transaction_screen.dart';
import 'screens/admin/admin_screens.dart';
import 'screens/shared/subscription_screen.dart';
import 'services/firebase_service.dart';
import 'services/local_cache_service.dart';
import 'services/app_config_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Phones: portrait only (a credit book in landscape leaves too little room).
  // Tablets (shortest side >= 600dp) can rotate freely.
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  if (view.physicalSize.shortestSide / view.devicePixelRatio < 600) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (!kIsWeb) {
    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
    } catch (_) {}
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LangProvider()),
        ChangeNotifierProvider(create: (_) => AppConfigProvider()),
      ],
      child: const Hsab(),
    ),
  );
}

class Hsab extends StatelessWidget {
  const Hsab({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    return MaterialApp(
      title: 'Hsab',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeProvider.mode,
      // Android 15+ draws apps edge-to-edge. Keep every screen's content above
      // the system navigation bar (3-button or gesture) so bottom buttons and
      // the last list items are never hidden; that strip shows the background.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        // Default status-bar icons: dark on light pages, light in dark mode.
        // App bars and the dark Welcome screen set their own.
        value: (Theme.of(context).brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        child: ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: SafeArea(top: false, left: false, right: false, child: child!),
        ),
      ),
      home: const AuthGate(),
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case AppRoutes.welcome:
            return _fade(const WelcomeScreen());
          case AppRoutes.login:
            return _fade(const LoginScreen());
          case AppRoutes.register:
            return _fade(const RegisterScreen());
          case AppRoutes.dashboard:
            return _fade(const DashboardScreen());
          case AppRoutes.adminDashboard:
            return _fade(const AdminDashboardScreen());
          case AppRoutes.adminUsers:
            return _fade(const AdminUsersScreen());
          case AppRoutes.subscription:
            return _slide(const SubscriptionScreen());
          case AppRoutes.addCustomer:
            return _slide(const AddCustomerScreen());
          case AppRoutes.customerProfile:
            final c = settings.arguments as CustomerModel;
            return _slide(CustomerProfileScreen(customer: c));
          case AppRoutes.addTransaction:
            final a = settings.arguments as Map<String, dynamic>;
            return _slide(AddTransactionScreen(
              customerID: a['customerID'],
              customerName: a['customerName'],
              type: a['type'],
              customerPhone: a['customerPhone'] ?? '',
            ));
          case AppRoutes.adminUserDetail:
            final u = settings.arguments as UserModel;
            return _slide(AdminUserDetailScreen(user: u));
        }
        return _fade(const AuthGate());
      },
    );
  }

  static PageRoute _fade(Widget page) => PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 200),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      );

  static PageRoute _slide(Widget page) => PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 250),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      );
}

// ── AUTH GATE ─────────────────────────────────────────────
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot>? _userSub;
  Timer? _timeoutTimer;

  User? _firebaseUser;
  UserModel? _userModel;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      if (mounted) setState(() => _ready = true);
      _listenAuth();
      return;
    }

    // Load from cache instantly
    final cached = await LocalCacheService.loadUser();
    if (mounted && cached != null) {
      setState(() {
        _firebaseUser = currentUser;
        _userModel = cached;
        _ready = true;
      });
    }

    // 3-second timeout
    _timeoutTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && !_ready) {
        setState(() { _firebaseUser = currentUser; _ready = true; });
      }
    });

    _subscribeUserDoc(currentUser.uid);
    _listenAuth();
  }

  void _listenAuth() {
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        _userSub?.cancel();
        LocalCacheService.clearUser();
        if (mounted) setState(() { _firebaseUser = null; _userModel = null; _ready = true; });
      } else if (_firebaseUser == null || user.uid != _firebaseUser!.uid) {
        _userSub?.cancel();
        if (mounted) setState(() => _firebaseUser = user);
        _subscribeUserDoc(user.uid);
      }
    });
  }

  void _subscribeUserDoc(String uid) {
    _userSub?.cancel();
    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
      (doc) async {
        if (!mounted || !doc.exists) return;
        final model = UserModel.fromFirestore(doc);
        await LocalCacheService.saveUser(model);
        if (mounted) setState(() { _userModel = model; _ready = true; });
      },
      onError: (_) {
        if (mounted && !_ready) setState(() => _ready = true);
      },
    );
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _userSub?.cancel();
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const _SplashScreen();
    // Signed out (or mid sign-up, before the user doc exists): Welcome stays the
    // root, so the Sign up / Log in screens pushed on top keep their state.
    const entry = WelcomeScreen();
    if (_firebaseUser == null) return entry;
    if (_userModel == null) return entry;
    if (_userModel!.status == 'disabled') {
      WidgetsBinding.instance.addPostFrameCallback((_) => FirebaseService.logout());
      return entry;
    }
    // Always check onboarding first
    if (!_userModel!.onboardingDone) return const OnboardingScreen();
    if (_userModel!.role == 'admin') return const AdminDashboardScreen();
    return const DashboardScreen();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.store_rounded, size: 64, color: AppTheme.primary),
            ),
            const SizedBox(height: 16),
            const Text('Hsab',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.primary)),
            const SizedBox(height: 4),
            const Text('Credit & Debt Management App',
                style: TextStyle(fontSize: 13, color: AppTheme.textGray)),
            const SizedBox(height: 48),
            const SizedBox(width: 24, height: 24,
                child: CircularProgressIndicator(color: AppTheme.primary, strokeWidth: 2.5)),
          ],
        ),
      ),
    );
  }
}
