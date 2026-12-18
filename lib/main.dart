import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/login_screen.dart';
import 'screens/main_screen.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';

final ThemeController themeController = ThemeController();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await themeController.load();
  runApp(const HabitApp());
}

class HabitApp extends StatelessWidget {
  const HabitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'SAHABAT SDAM',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildTheme(themeController.colorTheme, false),
          darkTheme: AppTheme.buildTheme(themeController.colorTheme, true),
          themeMode: themeController.isDark ? ThemeMode.dark : ThemeMode.light,
          home: const SplashScreen(),
        );
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    await Future.delayed(const Duration(milliseconds: 900));
    final status = await _apiService.verifySession();

    if (!mounted) return;
    final goHome = status == SessionStatus.valid || status == SessionStatus.offline;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => goHome ? const MainScreen() : const LoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.28)),
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                size: 68,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'SAHABAT SDAM',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Sistem Pantauan Kebiasaan Baik',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withOpacity(0.88),
              ),
            ),
            const SizedBox(height: 44),
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: Colors.white.withOpacity(0.9),
                strokeWidth: 2.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
