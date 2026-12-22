import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../../../core/utils/app_info.dart';
import '../../../preferences/data/app_preferences.dart';

/// Splash animé (~6 s) : des ondes partent du logo comme une goutte sur
/// l'eau (la goutte du logo), le logo apparaît, puis le slogan et les langues.
/// Une fine barre ocre avance jusqu'à la suite.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Durée d'affichage minimale du splash.
  static const duration = Duration(seconds: 6);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  // Chronologie complète du splash (apparitions + barre de progression).
  late final AnimationController _timeline = AnimationController(
    vsync: this,
    duration: SplashScreen.duration,
  );
  // Ondes en boucle derrière le logo.
  late final AnimationController _ripples = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  late final Animation<double> _logoFade = _interval(0.0, 0.16, Curves.easeOut);
  late final Animation<double> _logoScale = Tween<double>(
    begin: 0.82,
    end: 1,
  ).animate(_interval(0.0, 0.22, Curves.easeOutBack));
  late final Animation<double> _taglineIn = _interval(
    0.18,
    0.32,
    Curves.easeOutCubic,
  );
  late final Animation<double> _languagesIn = _interval(
    0.30,
    0.44,
    Curves.easeOutCubic,
  );

  Animation<double> _interval(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: _timeline,
        curve: Interval(begin, end, curve: curve),
      );

  @override
  void initState() {
    super.initState();
    _timeline.forward();
    _ripples.repeat();
    _start();
  }

  Future<void> _start() async {
    final audio = ref.read(audioGuideProvider);
    final prefsLoaded = ref.read(appPreferencesProvider.notifier).ensureLoaded();
    // Les 6 s du splash servent à préparer la voix du téléphone (lente à
    // démarrer) : la première lecture de l'écran suivant est alors immédiate.
    unawaited(
      prefsLoaded.then(
        (prefs) => audio.warmUp(prefs.language?.ttsLocale ?? 'fr-FR'),
      ),
    );
    // Futur emplacement de la vérification de mise à jour forcée (guide §8).
    final results = await Future.wait([
      prefsLoaded,
      Future<void>.delayed(SplashScreen.duration),
    ]);
    if (!mounted) return;

    final prefs = results.first as AppPreferencesState;
    // Langue et guidage vocal se règlent sur le même écran ; l'onboarding
    // n'est montré qu'à la première ouverture.
    if (prefs.language == null || !prefs.audioConfigured) {
      context.go(AppRoutes.language);
    } else if (!prefs.onboardingSeen) {
      context.go(AppRoutes.onboarding);
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  void dispose() {
    _timeline.dispose();
    _ripples.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onPrimary = AppColors.textOnPrimary;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.15),
              radius: 1.1,
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _RipplePainter(
                        animation: _ripples,
                        color: onPrimary,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: Image.asset(
                            'assets/images/logo_full_light.png',
                            height: 168,
                            semanticLabel: AppInfo.name,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _SlideFade(
                        animation: _taglineIn,
                        child: Text(
                          AppInfo.tagline,
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium?.copyWith(
                            color: onPrimary,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _SlideFade(
                        animation: _languagesIn,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xl,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 18,
                                height: 1.5,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              // NotoSans : le « ɔ » de Fɔngbè s'affiche bien.
                              // Flexible : pas de débordement avec un texte agrandi.
                              Flexible(
                                child: Text(
                                  'Français · Fɔngbè · English',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.accent,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Container(
                                width: 18,
                                height: 1.5,
                                color: AppColors.accent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: AppSpacing.xxxl,
                  child: Center(
                    child: SizedBox(
                      width: 120,
                      child: AnimatedBuilder(
                        animation: _timeline,
                        builder: (context, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.full),
                          child: LinearProgressIndicator(
                            value: _timeline.value,
                            minHeight: 3,
                            color: AppColors.accent,
                            backgroundColor: onPrimary.withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                    ),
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

class _SlideFade extends StatelessWidget {
  const _SlideFade({required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.4),
        end: Offset.zero,
      ).animate(animation),
      child: child,
    ),
  );
}

/// Trois cercles qui s'élargissent en s'effaçant, décalés dans le temps.
class _RipplePainter extends CustomPainter {
  _RipplePainter({required this.animation, required this.color})
    : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 40);
    final maxRadius = math.max(size.width, size.height) * 0.62;
    for (var i = 0; i < 3; i++) {
      final t = (animation.value + i / 3) % 1;
      final radius = 70 + (maxRadius - 70) * Curves.easeOut.transform(t);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withValues(alpha: (1 - t) * 0.16);
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_RipplePainter oldDelegate) => oldDelegate.color != color;
}
