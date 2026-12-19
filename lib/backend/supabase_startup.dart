import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'supabase_config.dart';

/// Shows the branded startup screen while the Supabase client is prepared.
class SupabaseStartup extends StatefulWidget {
  const SupabaseStartup({required this.child, super.key});

  final Widget child;

  @override
  State<SupabaseStartup> createState() => _SupabaseStartupState();
}

class _SupabaseStartupState extends State<SupabaseStartup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _scale = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
    _initialize();
  }

  Future<void> _initialize() async {
    if (!SupabaseConfig.isConfigured) {
      if (mounted) setState(() => _ready = true);
      return;
    }
    try {
      await SupabaseConfig.initialize();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return widget.child;
    if (_failed) return const _StartupFailureScreen();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'DMSans',
        scaffoldBackgroundColor: const Color(0xFFF4F8F6),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF14A06F)),
      ),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Image.asset(
                      'assets/brand/credix_logo.png',
                      width: 132,
                      height: 132,
                      semanticLabel: 'CREDIX logo',
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'CREDIX',
                  style: TextStyle(
                    color: Color(0xFF14201B),
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Getting things ready',
                  style: TextStyle(
                    color: Color(0xFF5F6B66),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                const SizedBox(
                  width: 156,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    borderRadius: BorderRadius.all(Radius.circular(4)),
                    backgroundColor: Color(0xFFDCE5DD),
                    color: Color(0xFF14A06F),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StartupFailureScreen extends StatelessWidget {
  const _StartupFailureScreen();

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'DMSans',
          scaffoldBackgroundColor: AppColors.background,
        ),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/brand/credix_logo.png',
                      width: 96,
                      height: 96,
                      semanticLabel: 'CREDIX logo',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'CREDIX couldn’t start',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Check your connection and Supabase setup, then relaunch the app.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
