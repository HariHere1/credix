import 'package:flutter/material.dart';
import 'backend/supabase_startup.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'screens/auth/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SupabaseStartup(child: ActivityPointsApp()));
}

class ActivityPointsApp extends StatelessWidget {
  const ActivityPointsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppThemeController.mode,
      builder: (context, mode, _) {
        final lightTheme = buildAppTheme(brightness: Brightness.light);
        final darkTheme = buildAppTheme(brightness: Brightness.dark);
        AppColors.darkMode = mode == ThemeMode.dark;

        return MaterialApp(
          title: 'CREDIX',
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: mode,
          scrollBehavior: const _CredixScrollBehavior(),
          themeAnimationDuration: const Duration(milliseconds: 280),
          themeAnimationCurve: Curves.easeInOut,
          builder: (context, child) => AnimatedTheme(
            data: Theme.of(context),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeInOut,
            child: ColoredBox(
              color: AppColors.background,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: const LoginScreen(),
        );
      },
    );
  }
}

class _CredixScrollBehavior extends MaterialScrollBehavior {
  const _CredixScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}
