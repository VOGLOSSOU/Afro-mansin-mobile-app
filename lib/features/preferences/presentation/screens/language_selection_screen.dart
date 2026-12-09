import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../../../core/i18n/app_strings.dart';
import '../../../../core/utils/app_info.dart';
import '../../data/app_preferences.dart';
import '../widgets/header_controls.dart';

class LanguageSelectionScreen extends ConsumerStatefulWidget {
  const LanguageSelectionScreen({super.key, this.fromSettings = false});

  final bool fromSettings;

  @override
  ConsumerState<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState
    extends ConsumerState<LanguageSelectionScreen> {
  AppLanguage? _zoomedLanguage;
  int _sequenceId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _runGuidedSequence();
    });
  }

  Future<void> _runGuidedSequence() async {
    final seq = ++_sequenceId;
    final audio = ref.read(audioGuideProvider);
    final enabled = ref.read(audioEnabledProvider);

    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted || seq != _sequenceId) return;

    if (enabled) {
      await audio.playPrompt(
        language: AppLanguage.fr,
        assetKey: AudioAssetKeys.welcomeLangs,
        fallbackText: 'Bienvenue. Choisissez votre langue.',
        enabled: true,
      );
      if (!mounted || seq != _sequenceId) return;
    }

    for (final lang in AppLanguage.values) {
      if (!mounted || seq != _sequenceId) return;
      setState(() => _zoomedLanguage = lang);

      final assetKey = switch (lang) {
        AppLanguage.fr => AudioAssetKeys.langFr,
        AppLanguage.fon => AudioAssetKeys.langFon,
        AppLanguage.en => AudioAssetKeys.langEn,
      };
      final fallback = switch (lang) {
        AppLanguage.fr => 'Français',
        AppLanguage.fon => null,
        AppLanguage.en => 'English',
      };

      final played = enabled
          ? await audio.playPrompt(
              language: lang,
              assetKey: assetKey,
              fallbackText: fallback,
              enabled: true,
            )
          : false;
      if (!mounted || seq != _sequenceId) return;

      // Si le son n'existe pas encore (ex. Fongbe en attente d'enregistrement)
      // ou si l'audio est coupé, garder le zoom brièvement visible.
      if (!played) {
        await Future<void>.delayed(const Duration(milliseconds: 650));
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 180));
      }
      if (!mounted || seq != _sequenceId) return;
    }

    if (mounted && seq == _sequenceId) {
      setState(() => _zoomedLanguage = null);
    }
  }

  Future<void> _selectLanguage(AppLanguage lang) async {
    final seq = ++_sequenceId;
    final audio = ref.read(audioGuideProvider);
    await audio.stop();

    if (!mounted) return;
    setState(() => _zoomedLanguage = lang);
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (!mounted || seq != _sequenceId) return;

    final controller = ref.read(appPreferencesProvider.notifier);
    await controller.setLanguage(lang);
    final prefs = await controller.ensureLoaded();
    if (!mounted) return;

    if (widget.fromSettings) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
      return;
    }

    if (!prefs.audioConfigured) {
      context.go(AppRoutes.speakerSetup);
    } else if (!prefs.onboardingSeen) {
      context.go(AppRoutes.onboarding);
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  void dispose() {
    _sequenceId++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.primaryDark, AppColors.primary],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      if (widget.fromSettings)
                        IconButton(
                          tooltip: 'Retour',
                          onPressed: () {
                            ref.read(audioGuideProvider).stop();
                            if (context.canPop()) {
                              context.pop();
                            } else {
                              context.go(AppRoutes.home);
                            }
                          },
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textOnPrimary,
                          ),
                        )
                      else
                        const SizedBox(width: 48),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Réécouter les langues',
                        onPressed: _runGuidedSequence,
                        icon: const Icon(
                          Icons.replay_rounded,
                          color: AppColors.textOnPrimary,
                        ),
                      ),
                      const SpeakerToggleButton(onLightBackground: false),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                        vertical: AppSpacing.md,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/images/logo_symbol_light.png',
                              height: 76,
                              semanticLabel: AppInfo.name,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              AppInfo.name,
                              style: textTheme.headlineLarge?.copyWith(
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Français · Fɔngbè · English',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textOnPrimary.withValues(
                                  alpha: 0.9,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            for (final lang in AppLanguage.values) ...[
                              _LanguageCard(
                                language: lang,
                                zoomed: _zoomedLanguage == lang,
                                onTap: () => _selectLanguage(lang),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              AppStrings.fr.shortDisclaimer,
                              textAlign: TextAlign.center,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textOnPrimary.withValues(
                                  alpha: 0.78,
                                ),
                                height: 1.4,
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
        ),
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.language,
    required this.zoomed,
    required this.onTap,
  });

  final AppLanguage language;
  final bool zoomed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badge = switch (language) {
      AppLanguage.fr => 'FR',
      AppLanguage.fon => 'FON',
      AppLanguage.en => 'EN',
    };

    return AnimatedScale(
      scale: zoomed ? 1.07 : 1.0,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      child: Material(
        color: zoomed
            ? AppColors.textOnPrimary
            : AppColors.textOnPrimary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: zoomed
                    ? AppColors.accent
                    : AppColors.textOnPrimary.withValues(alpha: 0.45),
                width: zoomed ? 2.5 : 1.5,
              ),
              boxShadow: zoomed
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: zoomed
                        ? AppColors.primarySurface
                        : AppColors.textOnPrimary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    badge,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: zoomed
                          ? AppColors.primaryDark
                          : AppColors.textOnPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  // NotoSans explicite (via bodyLarge) pour bien rendre « ɔ » de Fɔngbè.
                  child: Text(
                    language.displayName,
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: zoomed
                          ? AppColors.primaryDark
                          : AppColors.textOnPrimary,
                    ),
                  ),
                ),
                Icon(
                  zoomed
                      ? Icons.volume_up_rounded
                      : Icons.chevron_right_rounded,
                  color: zoomed
                      ? AppColors.primary
                      : AppColors.textOnPrimary.withValues(alpha: 0.9),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
