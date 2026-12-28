import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'firebase_options.dart';
import 'screens/admin_home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/reviewer_home_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/student_home_screen.dart';
import 'services/auth_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const CampusPermitApp());
}

class CampusPermitApp extends StatelessWidget {
  final AuthController? authController;

  const CampusPermitApp({super.key, this.authController});

  @override
  Widget build(BuildContext context) {
    final child = MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: const _AuthGate(),
    );

    if (authController != null) {
      return ChangeNotifierProvider<AuthController>.value(
        value: authController!,
        child: child,
      );
    }

    return ChangeNotifierProvider<AuthController>(
      create: (_) => AuthController(),
      child: child,
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    switch (auth.status) {
      case AuthStatus.loading:
        return const _SplashScreen();
      case AuthStatus.unauthenticated:
        return const SignInScreen();
      case AuthStatus.unregistered:
        return const OnboardingScreen();
      case AuthStatus.authenticated:
        final role = auth.profile?.role ?? 'student';
        switch (role) {
          case 'student':
            return const StudentHomeScreen();
          case 'faculty':
          case 'hod':
          case 'principal':
            return const ReviewerHomeScreen();
          case 'admin':
            return const AdminHomeScreen();
          default:
            return const StudentHomeScreen();
        }
    }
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryBright],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                color: Colors.white,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              AppConfig.appName,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
