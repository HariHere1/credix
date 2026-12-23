import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'supabase_config.dart';

const _splashGreen = Color(0xFF023A27);
const _logoSize = 240.0;

/// Runs the startup animation while the Supabase client is prepared.
class SupabaseStartup extends StatefulWidget {
  const SupabaseStartup({required this.child, super.key});

  final Widget child;

  @override
  State<SupabaseStartup> createState() => _SupabaseStartupState();
}

class _SupabaseStartupState extends State<SupabaseStartup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _exitController;
  bool _ready = false;
  bool _failed = false;
  bool _animationFinished = false;
  bool _animationStarted = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _leaving = true);
        }
      });
    _initialize();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationStarted || _animationFinished) return;
    _animationStarted = true;
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.value = 1;
      _finishAfterReducedMotionPause();
    } else {
      _controller.forward().whenComplete(_finishAnimation);
    }
  }

  Future<void> _finishAfterReducedMotionPause() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    _finishAnimation();
  }

  void _finishAnimation() {
    if (!mounted) return;
    setState(() => _animationFinished = true);
    _startExitIfReady();
  }

  Future<void> _initialize() async {
    if (!SupabaseConfig.isConfigured) {
      if (mounted) {
        setState(() => _ready = true);
        _startExitIfReady();
      }
      return;
    }
    try {
      await SupabaseConfig.initialize();
      if (mounted) {
        setState(() => _ready = true);
        _startExitIfReady();
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _startExitIfReady() {
    if (_ready && _animationFinished && !_exitController.isAnimating) {
      _exitController.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const _StartupFailureScreen();
    if (_leaving) return widget.child;

    final animationDone = _animationFinished || _controller.value >= 1;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _splashTheme(Brightness.light),
      darkTheme: _splashTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: Scaffold(
        backgroundColor: _splashGreen,
        body: SafeArea(
          child: FadeTransition(
            opacity: Tween<double>(begin: 1, end: 0).animate(
              CurvedAnimation(parent: _exitController, curve: Curves.easeInOut),
            ),
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = _controller.value;
                  final cProgress = Curves.easeInOutCubic.transform(
                    _interval(t, 0, 0.25),
                  );
                  final ribbonProgress = Curves.easeInOutCubic.transform(
                    _interval(t, 0.222, 0.403),
                  );
                  final badgeProgress = Curves.easeOutCubic.transform(
                    _interval(t, 0.222, 0.403),
                  );
                  final checkProgress = Curves.easeInOutCubic.transform(
                    _interval(t, 0.403, 0.556),
                  );
                  final bounce = _badgeBounce(t);
                  final arrowProgress = Curves.easeInOutCubic.transform(
                    _interval(t, 0.639, 0.875),
                  );
                  final titleProgress = Curves.easeInOutCubic.transform(
                    _interval(t, 0.806, 0.944),
                  );

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: _logoSize,
                        height: _logoSize,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipPath(
                              clipper: _CRevealClipper(cProgress),
                              child: Image.asset(
                                'assets/brand/logo_c.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                            Transform.scale(
                              scaleX: 0.2 + 0.8 * ribbonProgress,
                              scaleY: 0.2 + 0.8 * ribbonProgress,
                              child: Opacity(
                                opacity: ribbonProgress,
                                child: Image.asset(
                                  'assets/brand/logo_ribbons.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            Transform.scale(
                              scale: (0.72 + 0.28 * badgeProgress) * (1 + bounce),
                              child: Image.asset(
                                'assets/brand/logo_badge.png',
                                fit: BoxFit.contain,
                              ),
                            ),
                            CustomPaint(
                              painter: _BadgeCheckPainter(checkProgress),
                            ),
                            _ArrowReveal(progress: arrowProgress),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Opacity(
                        opacity: titleProgress,
                        child: Transform.translate(
                          offset: Offset(0, 8 * (1 - titleProgress)),
                          child: const Text(
                            'CREDIX',
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'DMSans',
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 120),
                        opacity: animationDone && !_ready ? 1 : 0,
                        child: const SizedBox(
                          width: 156,
                          child: LinearProgressIndicator(
                            minHeight: 2,
                            borderRadius: BorderRadius.all(Radius.circular(4)),
                            backgroundColor: Color(0x557DEB93),
                            color: Color(0xFF7DEB93),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

ThemeData _splashTheme(Brightness brightness) => ThemeData(
      brightness: brightness,
      useMaterial3: true,
      fontFamily: 'DMSans',
      scaffoldBackgroundColor: _splashGreen,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF7DEB93),
        brightness: brightness,
      ),
    );

double _interval(double value, double begin, double end) =>
    ((value - begin) / (end - begin)).clamp(0.0, 1.0);

double _badgeBounce(double t) {
  final bounceProgress = _interval(t, 0.556, 0.681);
  if (bounceProgress == 0 || bounceProgress == 1) return 0;
  return math.sin(bounceProgress * math.pi * 2) * 0.045;
}

class _ArrowReveal extends StatelessWidget {
  const _ArrowReveal({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    if (progress <= 0) return const SizedBox.expand();
    final arrow = Image.asset('assets/brand/logo_arrow.png', fit: BoxFit.contain);
    if (progress >= 1) return arrow;

    final edge = progress.clamp(0.001, 1.0);
    final softEdge = (edge - 0.1).clamp(0.0, edge);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: const [Colors.transparent, Colors.white, Colors.white],
        stops: [softEdge, edge, 1],
      ).createShader(bounds),
      child: arrow,
    );
  }
}

class _CRevealClipper extends CustomClipper<Path> {
  const _CRevealClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.longestSide;
    final start = -math.pi / 4;
    final sweep = math.pi * 1.5 * progress;
    return Path()
      ..moveTo(center.dx, center.dy)
      ..lineTo(
        center.dx + math.cos(start) * radius,
        center.dy + math.sin(start) * radius,
      )
      ..arcTo(
        Rect.fromCircle(center: center, radius: radius),
        start,
        -sweep,
        false,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant _CRevealClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _BadgeCheckPainter extends CustomPainter {
  const _BadgeCheckPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.449, size.height * 0.507)
      ..lineTo(size.width * 0.486, size.height * 0.542)
      ..lineTo(size.width * 0.556, size.height * 0.462);
    final metrics = path.computeMetrics().toList();
    final fullLength = metrics.fold<double>(0, (sum, metric) => sum + metric.length);
    var remaining = fullLength * progress;
    final shown = Path();
    for (final metric in metrics) {
      final length = math.min(remaining, metric.length);
      if (length > 0) shown.addPath(metric.extractPath(0, length), Offset.zero);
      remaining -= length;
      if (remaining <= 0) break;
    }
    canvas.drawPath(
      shown,
      Paint()
        ..color = _splashGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.027
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _BadgeCheckPainter oldDelegate) =>
      oldDelegate.progress != progress;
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
