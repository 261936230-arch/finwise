import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'providers/current_user_provider.dart';
import 'services/user_service.dart';
import 'services/analytics/analytics_service.dart';
import 'services/auth/auth_service.dart';
import 'services/notifications/notification_service.dart';
import 'services/monthly_reset_service.dart';
import 'theme.dart';

// Top-level function for handling background messages
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Note: For background messages in a separate isolate, Firebase will be
  // auto-initialized by the platform. We don't manually initialize here.
  debugPrint('Handling a background message: ${message.messageId}');
}

// Service instances - initialized after Firebase
late final NotificationService notificationService;
late final AnalyticsService analyticsService;
late final CurrentUserProvider currentUserProvider;

void main() {
  debugPrint('[MAIN] Starting app...');
  runZonedGuarded(() async {
    debugPrint('[MAIN] Inside runZonedGuarded');
    WidgetsFlutterBinding.ensureInitialized();
    debugPrint('[MAIN] Widgets binding initialized');
    
    // Initialize Firebase only if not already initialized
    try {
      debugPrint('[MAIN] Initializing Firebase...');
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      debugPrint('[MAIN] Firebase initialized successfully');
    } catch (e) {
      if (e.toString().contains('duplicate-app')) {
        debugPrint('[MAIN] Firebase already initialized, skipping...');
      } else {
        debugPrint('[MAIN] Firebase initialization error: $e');
        rethrow;
      }
    }
    
    // Enable/disable Crashlytics collection based on build mode.
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
    
    // Debug forced sign-out removed. Uncomment below only if you need to always start unauthenticated.
    // if (kDebugMode) {
    //   debugPrint('[MAIN] Debug mode: signing out user for fresh login testing...');
    //   try {
    //     await FirebaseAuth.instance.signOut();
    //     debugPrint('[MAIN] User signed out successfully');
    //   } catch (e) {
    //     debugPrint('[MAIN] Error signing out user: $e');
    //   }
    // }
    
    // Register background message handler BEFORE initializing notification service
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    
    // Initialize services AFTER Firebase is initialized
    notificationService = NotificationService();
    analyticsService = AnalyticsService();
    currentUserProvider = CurrentUserProvider();
    
    debugPrint('[MAIN] Initializing notification service...');
    try {
      await notificationService.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          debugPrint('[MAIN] Notification service initialization timed out, continuing anyway');
        },
      );
      debugPrint('[MAIN] Notification service initialized');
    } catch (e) {
      debugPrint('[MAIN] Error initializing notification service: $e, continuing anyway');
    }
    
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    
    debugPrint('[MAIN] Running app...');
    runApp(const MyApp());
    debugPrint('[MAIN] App running!');
  }, (error, stack) {
    debugPrint('[MAIN] ERROR in runZonedGuarded: $error');
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  });
  debugPrint('[MAIN] After runZonedGuarded');
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.backgroundColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryColor,
        brightness: Brightness.dark,
        primary: AppColors.primaryColor,
        secondary: AppColors.primaryColor,
      ),
      textTheme: GoogleFonts.manropeTextTheme(ThemeData.dark().textTheme),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kRadius),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
          padding: const EdgeInsets.symmetric(vertical: 12),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          minimumSize: const Size(110, 48),
        ),
      ),
      cardColor: AppColors.surfaceColor,
      appBarTheme: const AppBarTheme(backgroundColor: AppColors.backgroundColor, elevation: 0),
    );

    return ChangeNotifierProvider(
      create: (_) => CurrentUserProvider(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Finwise',
        theme: theme,
        navigatorObservers: <NavigatorObserver>[analyticsService.observer],
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final AuthService _authService;
  
  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    debugPrint('[AuthGate] Initialized');
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('[AuthGate] Building...');
    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      builder: (context, snapshot) {
        debugPrint('[AuthGate] ConnectionState: ${snapshot.connectionState}, HasData: ${snapshot.hasData}');
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.backgroundColor,
            body: Center(child: CircularProgressIndicator(color: AppColors.primaryColor)),
          );
        }
        
        if (snapshot.hasError) {
          debugPrint('[AuthGate] Error: ${snapshot.error}');
          return const LoginScreen();
        }
        
        if (snapshot.hasData && snapshot.data != null) {
          final user = snapshot.data!;
          final name = user.displayName ?? user.email?.split('@').first ?? 'User';
          debugPrint('[AuthGate] User logged in: $name');

          // Ensure user profile document exists (non-blocking, failure-safe)
          unawaited(UserService.instance.createUserIfMissing(user.uid).catchError((e) {
            debugPrint('[AuthGate] createUserIfMissing failed: $e');
          }));

          // Check and perform monthly reset if needed
          unawaited(MonthlyResetService.instance.checkAndPerformMonthlyReset(user.uid).catchError((e) {
            debugPrint('[AuthGate] Monthly reset check failed: $e');
          }));

          // Start listening to current user changes via Provider
          final userProvider = context.read<CurrentUserProvider>();
          userProvider.listenToUser(user.uid);
          return MainNavigationScreen(userName: name);
        }
        
        debugPrint('[AuthGate] No user, showing login');
        return const LoginScreen();
      },
    );
  }
}

/// After implementing auth → user service wiring:
/// Run:
/// flutter clean
/// flutter pub get
/// dart analyze
/// flutter run
