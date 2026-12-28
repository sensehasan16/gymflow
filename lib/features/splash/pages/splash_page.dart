import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/env_config.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../../auth/pages/login_page.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/pages/dashboard_page.dart';

/// Menandai apakah splash animasi awal sudah selesai ditampilkan.
class SplashCompletedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markCompleted() => state = true;
}

final splashCompletedProvider =
    NotifierProvider<SplashCompletedNotifier, bool>(
  SplashCompletedNotifier.new,
);

/// Splash screen animasi pembuka (~2,6 detik) menggunakan aset logo asli:
/// 1. 0–700 ms    : logo_mark.png terbuka dengan sapuan melingkar searah huruf G + skala 0.9 -> 1.0
/// 2. 700–1600 ms : logo_wordmark.png naik & muncul (400 ms), tahan 500 ms, lalu memudar
/// 3. 1600–2100 ms: lingkaran #D97706 membesar dari tengah logo hingga memenuhi layar (500 ms)
/// 4. 2100–2600 ms: warna #D97706 menyusut ke kartu check-in Dashboard atau tombol Masuk Login (500 ms)
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  bool _navigated = false;
  bool _goToDashboard = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finishSplash();
      }
    });
    _checkSession();
  }

  Future<void> _checkSession() async {
    final client = ref.read(supabaseClientProvider);
    if (!EnvConfig.isConfigured || client == null) {
      if (mounted) setState(() => _goToDashboard = true);
      return;
    }

    final hasSession = client.auth.currentSession != null;
    if (!hasSession) {
      if (mounted) setState(() => _goToDashboard = false);
      return;
    }

    try {
      final repo = ref.read(authRepositoryProvider);
      final admin = await repo?.fetchCurrentAdmin();
      if (mounted) {
        setState(() => _goToDashboard = admin != null);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _goToDashboard = hasSession);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _finishSplash();
      });
    } else {
      _controller.forward();
    }
  }

  void _finishSplash() {
    if (_navigated || !mounted) return;
    _navigated = true;
    ref.read(splashCompletedProvider.notifier).markCompleted();
    context.go(_goToDashboard ? '/' : '/login');
  }

  @override
  void dispose() {
    _controller.stop();
    _controller.dispose();
    super.dispose();
  }

  double _interval(double t, double begin, double end, Curve curve) {
    if (t <= begin) return 0.0;
    if (t >= end) return 1.0;
    return curve.transform((t - begin) / (end - begin));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final safeTop = MediaQuery.paddingOf(context).top;
          final fullRect = Rect.fromLTWH(0, 0, width, height);
          final maxDiameter = math.sqrt(width * width + height * height) * 1.15;

          // Target rect penyusutan warna #D97706:
          // - Jika sudah login: posisi kartu banner gym di Dashboard (lalu memudar ke foto banner)
          // - Jika belum login: tombol "Masuk ke Dashboard" di Login
          final Rect targetRect = _goToDashboard
              ? Rect.fromLTWH(16, safeTop + 80, width - 32, 224)
              : Rect.fromCenter(
                  center: Offset(width / 2, height * 0.72),
                  width: math.min(width - 80, 380),
                  height: 50,
                );
          final double targetRadius = _goToDashboard ? 20.0 : 999.0;

          return AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;

              // 1) 0 - 700 ms (0.000 - 0.269): Sapuan melingkar logo G + skala 0.9 -> 1.0
              final sweepProgress = _interval(
                t,
                0.0,
                700 / 2600,
                Curves.easeInOutCubic,
              );
              final markScale = 0.9 + (0.1 * sweepProgress);

              // 2) 700 - 1100 ms: Wordmark naik & muncul; tahan 500 ms (1100-1600 ms); memudar 1600-1850 ms
              final wordmarkIn = _interval(
                t,
                700 / 2600,
                1100 / 2600,
                Curves.easeOutCubic,
              );
              final logoFadeOut = _interval(
                t,
                1600 / 2600,
                1850 / 2600,
                Curves.easeIn,
              );
              final wordmarkOpacity = (wordmarkIn * (1.0 - logoFadeOut)).clamp(
                0.0,
                1.0,
              );
              final markOpacity = (1.0 - logoFadeOut).clamp(0.0, 1.0);

              // 3) 1600 - 2100 ms (0.615 - 0.808): Lingkaran #D97706 membesar memenuhi layar
              final expandProgress = _interval(
                t,
                1600 / 2600,
                2100 / 2600,
                Curves.easeInOutCubic,
              );

              // 4) 2100 - 2600 ms (0.808 - 1.000): Menyusut ke kartu check-in Dashboard / tombol Masuk
              final shrinkProgress = _interval(
                t,
                2100 / 2600,
                1.0,
                Curves.easeInOutCubic,
              );
              final isShrinkPhase = t >= 2100 / 2600;

              final logoCenter = Offset(width / 2, height / 2 - 28);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Latar tujuan muncul di balik fase penyusutan
                  if (isShrinkPhase)
                    IgnorePointer(
                      child: _goToDashboard
                          ? const DashboardPage()
                          : const LoginPage(),
                    )
                  else
                    const ColoredBox(color: AppColors.background),

                  // Logo mark + wordmark (fase 1 & 2)
                  if (!isShrinkPhase)
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(
                            opacity: markOpacity,
                            child: Transform.scale(
                              scale: markScale,
                              child: ClipPath(
                                clipper: _CircularGSweepClipper(sweepProgress),
                                child: Image.asset(
                                  'assets/images/logo_mark.png',
                                  width: 148,
                                  height: 148,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Opacity(
                            opacity: wordmarkOpacity,
                            child: Transform.translate(
                              offset: Offset(0, 18 * (1.0 - wordmarkIn)),
                              child: Image.asset(
                                'assets/images/logo_wordmark.png',
                                width: 176,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Fase 3: Lingkaran #D97706 membesar dari tengah logo
                  if (!isShrinkPhase && expandProgress > 0)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _ExpandingCirclePainter(
                          center: logoCenter,
                          radius: (maxDiameter / 2) * expandProgress,
                          color: AppColors.primaryButton,
                        ),
                      ),
                    ),

                  // Fase 4: Warna #D97706 menyusut menjadi kartu check-in / tombol Masuk
                  if (isShrinkPhase)
                    Builder(
                      builder: (context) {
                        final rect = Rect.lerp(
                          fullRect,
                          targetRect,
                          shrinkProgress,
                        )!;
                        final radius =
                            targetRadius *
                            Curves.easeOut.transform(shrinkProgress);
                        final overlayOpacity = (1.0 -
                                _interval(
                                  shrinkProgress,
                                  0.55,
                                  1.0,
                                  Curves.easeOut,
                                ))
                            .clamp(0.0, 1.0);
                        return Positioned.fromRect(
                          rect: rect,
                          child: Opacity(
                            opacity: overlayOpacity,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.primaryButton,
                                borderRadius: BorderRadius.circular(radius),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Clipper sapuan melingkar berlawanan arah jarum jam mengikuti goresan huruf G
/// (mulai dari ujung atas-kanan, menyapu ke kiri, bawah, kanan, lalu menutup penuh).
class _CircularGSweepClipper extends CustomClipper<Path> {
  const _CircularGSweepClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final path = Path();
    if (progress <= 0) return path;
    if (progress >= 1.0) {
      path.addRect(Offset.zero & size);
      return path;
    }

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    const startAngle = -math.pi / 4; // Ujung atas-kanan huruf G
    final sweepAngle = -2 * math.pi * progress; // Berlawanan arah jarum jam

    path.moveTo(center.dx, center.dy);
    path.arcTo(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
    );
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _CircularGSweepClipper oldClipper) {
    return oldClipper.progress != progress;
  }
}

class _ExpandingCirclePainter extends CustomPainter {
  const _ExpandingCirclePainter({
    required this.center,
    required this.radius,
    required this.color,
  });

  final Offset center;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (radius <= 0) return;
    final paint = Paint()..color = color;
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _ExpandingCirclePainter oldDelegate) {
    return oldDelegate.radius != radius ||
        oldDelegate.center != center ||
        oldDelegate.color != color;
  }
}
