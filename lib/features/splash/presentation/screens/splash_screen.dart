import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/app_info.dart';
import '../../../preferences/data/app_preferences.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  // Durée d'affichage : le logo pulse pendant ~6 s avant de passer à la suite
  static const _minDisplay = Duration(seconds: 6);

  // Apparition initiale
  late final AnimationController _introController;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  // Pulsation du logo (« respiration ») après l'apparition
  late final AnimationController _pulseController;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fade = CurvedAnimation(parent: _introController, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOutBack),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _pulse = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _introController.forward().whenComplete(() {
      if (mounted) _pulseController.repeat(reverse: true);
    });
    _start();
  }

  Future<void> _start() async {
    // Futur emplacement de la vérification de mise à jour forcée (guide §8).
    final results = await Future.wait([
      ref.read(appPreferencesProvider.notifier).ensureLoaded(),
      Future<void>.delayed(_minDisplay),
    ]);
    if (!mounted) return;

    final prefs = results.first as AppPreferencesState;
    if (prefs.language == null) {
      context.go(AppRoutes.language);
    } else if (!prefs.audioConfigured) {
      context.go(AppRoutes.speakerSetup);
    } else if (!prefs.onboardingSeen) {
      context.go(AppRoutes.onboarding);
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: _pulse,
                  child: Image.asset(
                    'assets/images/logo_full_light.png',
                    height: 180,
                    semanticLabel: AppInfo.name,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  AppInfo.tagline,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textOnPrimary.withValues(alpha: 0.9),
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
