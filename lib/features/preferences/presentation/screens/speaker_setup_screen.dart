import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../../../core/i18n/app_strings.dart';
import '../../data/app_preferences.dart';

class SpeakerSetupScreen extends ConsumerStatefulWidget {
  const SpeakerSetupScreen({super.key});

  @override
  ConsumerState<SpeakerSetupScreen> createState() => _SpeakerSetupScreenState();
}

class _SpeakerSetupScreenState extends ConsumerState<SpeakerSetupScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _speakPrompt();
    });
  }

  Future<void> _speakPrompt() async {
    final lang = ref.read(currentLanguageProvider);
    final strings = AppStrings.of(lang);
    await ref
        .read(audioGuideProvider)
        .playPrompt(
          language: lang,
          assetKey: AudioAssetKeys.speakerPrompt,
          fallbackText: strings.speakerPromptVoice,
          enabled: true,
        );
  }

  Future<void> _chooseAudio(bool enabled) async {
    final audio = ref.read(audioGuideProvider);
    await audio.stop();

    final controller = ref.read(appPreferencesProvider.notifier);
    await controller.setAudioEnabled(enabled, markConfigured: true);
    final prefs = await controller.ensureLoaded();
    if (!mounted) return;

    if (!prefs.onboardingSeen) {
      context.go(AppRoutes.onboarding);
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(currentLanguageProvider);
    final strings = AppStrings.of(lang);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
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
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: strings.listenAgain,
                    onPressed: _speakPrompt,
                    icon: const Icon(
                      Icons.volume_up_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: const BoxDecoration(
                            color: AppColors.primarySurface,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.volume_up_rounded,
                            size: 48,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          strings.speakerPromptTitle,
                          textAlign: TextAlign.center,
                          style: textTheme.headlineLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          strings.speakerPromptSubtitle,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (lang == AppLanguage.fon) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            strings.fonDraftNotice,
                            textAlign: TextAlign.center,
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xxl),
                        FilledButton.icon(
                          onPressed: () => _chooseAudio(true),
                          icon: const Icon(Icons.volume_up_rounded),
                          label: Text(strings.speakerYes),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _chooseAudio(false),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              side: const BorderSide(color: AppColors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                            ),
                            icon: const Icon(
                              Icons.volume_off_rounded,
                              color: AppColors.textSecondary,
                            ),
                            label: Text(
                              strings.speakerNo,
                              style: textTheme.labelLarge?.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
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
    );
  }
}
