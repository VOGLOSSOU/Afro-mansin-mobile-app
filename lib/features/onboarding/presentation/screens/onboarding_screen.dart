import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../../../core/i18n/app_strings.dart';
import '../../../preferences/data/app_preferences.dart';
import '../../../preferences/presentation/widgets/header_controls.dart';

/// Onboarding ultracourt : phrase de sécurité essentielle, visuelle et lue en audio.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(audioEnabledProvider)) {
        _speakSafety(force: false);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(
      const AssetImage('assets/images/onboarding_3.jpg'),
      context,
      onError: (_, _) {},
    );
  }

  Future<void> _speakSafety({bool force = true}) async {
    final lang = ref.read(currentLanguageProvider);
    final strings = AppStrings.of(lang);
    final enabled = force || ref.read(audioEnabledProvider);
    await ref
        .read(audioGuideProvider)
        .playPrompt(
          language: lang,
          assetKey: AudioAssetKeys.safetyPhrase,
          fallbackText: strings.safetyPhrase,
          enabled: enabled,
        );
  }

  Future<void> _finish() async {
    await ref.read(audioGuideProvider).stop();
    await ref.read(appPreferencesProvider.notifier).markOnboardingSeen();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(currentLanguageProvider);
    final strings = AppStrings.of(lang);
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/onboarding_3.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.5, 0),
              errorBuilder: (_, _, _) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.primary, AppColors.primaryDark],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.25, 0.6, 1.0],
                  colors: [
                    AppColors.shade.withValues(alpha: 0.45),
                    AppColors.shade.withValues(alpha: 0.2),
                    AppColors.shade.withValues(alpha: 0.78),
                    AppColors.shade.withValues(alpha: 0.94),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: strings.changeLanguage,
                          onPressed: () {
                            ref.read(audioGuideProvider).stop();
                            context.go(AppRoutes.language);
                          },
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textOnPrimary,
                          ),
                        ),
                        const Spacer(),
                        const SpeakerToggleButton(onLightBackground: false),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.md,
                          AppSpacing.xl,
                          AppSpacing.xl,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - AppSpacing.xl)
                                .clamp(0.0, double.infinity),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.textOnPrimary.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.health_and_safety_outlined,
                                  size: 32,
                                  color: AppColors.textOnPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Text(
                                strings.safetyTitle,
                                style: textTheme.headlineLarge?.copyWith(
                                  color: AppColors.textOnPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                strings.safetyShortHint,
                                style: textTheme.bodyLarge?.copyWith(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                strings.safetyPhrase,
                                style: textTheme.bodyLarge?.copyWith(
                                  color: AppColors.textOnPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (lang == AppLanguage.fon) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  strings.fonDraftNotice,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.textOnPrimary.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.lg),
                              OutlinedButton.icon(
                                onPressed: () => _speakSafety(force: true),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textOnPrimary,
                                  side: BorderSide(
                                    color: AppColors.textOnPrimary.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.volume_up_rounded),
                                label: Text(strings.listenAgain),
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              FilledButton(
                                onPressed: _finish,
                                child: Text(strings.startAction),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
