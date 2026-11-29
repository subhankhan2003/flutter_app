import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/main_screen.dart';
import 'screens/insight_screen.dart';
import 'screens/memory_recall_screen.dart';
import 'screens/new_entry_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'services/user_data_service.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final themeController = ThemeController();
  await themeController.load();
  runApp(MyEmotionalBuddyApp(themeController: themeController));
}

class MyEmotionalBuddyApp extends StatelessWidget {
  final ThemeController themeController;

  const MyEmotionalBuddyApp({super.key, required this.themeController});

  @override
  Widget build(BuildContext context) {
    return ThemeScope(
      controller: themeController,
      child: ListenableBuilder(
        listenable: themeController,
        builder: (context, _) {
          return MaterialApp(
            title: 'My Emotional Buddy',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeController.themeMode,
            initialRoute: '/splash',
            onGenerateRoute: (settings) {
              switch (settings.name) {
                case '/splash':
                  return _fadeRoute(const SplashScreen());
                case '/onboarding':
                  return _fadeRoute(const OnboardingScreen());
                case '/wrapper':
                  return _fadeRoute(const AuthWrapper());
                case '/auth':
                  return _slideRoute(const AuthScreen());
                case '/main':
                  return _fadeRoute(const MainScreen());
                case '/insight':
                  final id = settings.arguments as String? ?? '1';
                  return _slideRoute(InsightScreen(entryId: id));
                case '/memory':
                  return _slideRoute(const MemoryRecallScreen());
                case '/new-entry':
                  return _slideRoute(const NewEntryScreen());
                case '/profile-setup':
                  return _fadeRoute(const ProfileSetupScreen());
                default:
                  return _fadeRoute(const SplashScreen());
              }
            },
          );
        },
      ),
    );
  }

  PageRouteBuilder _fadeRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 350),
    );
  }

  PageRouteBuilder _slideRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        final tween = Tween(begin: const Offset(1.0, 0.0), end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeInOut));
        return SlideTransition(position: animation.drive(tween), child: child);
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: pal.background,
            body: Center(
              child: CircularProgressIndicator(color: pal.primary),
            ),
          );
        }
        if (snapshot.hasData && snapshot.data != null) {
          return StreamBuilder<UserStats>(
            stream: UserDataService.instance.streamUserStats(),
            builder: (ctx, statsSnapshot) {
              if (statsSnapshot.connectionState == ConnectionState.waiting) {
                return Scaffold(
                  backgroundColor: pal.background,
                  body: Center(
                    child: CircularProgressIndicator(color: pal.primary),
                  ),
                );
              }
              if (statsSnapshot.hasData && statsSnapshot.data!.isProfileSetup) {
                return const MainScreen();
              }
              return const ProfileSetupScreen();
            },
          );
        }
        return const AuthScreen();
      },
    );
  }
}
