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

/// Premier écran après le splash : la langue ET le guidage vocal se règlent
/// ici, puis « Continuer » mène à l'onboarding (première fois) ou à l'accueil.
/// Ouvert depuis l'en-tête (`fromSettings`), il sert à changer ces réglages.
class LanguageSelectionScreen extends ConsumerStatefulWidget {
  const LanguageSelectionScreen({super.key, this.fromSettings = false});

  final bool fromSettings;

  @override
  ConsumerState<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState
    extends ConsumerState<LanguageSelectionScreen> {
  AppLanguage? _selected;
  AppLanguage? _highlighted;
  late bool _audio;
  int _sequenceId = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(appPreferencesProvider).asData?.value;
    _selected = prefs?.language;
    // Voix activée par défaut : l'app est pensée pour être écoutée.
    _audio = prefs?.audioEnabled ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _selected == null) _runGuidedSequence();
    });
  }

  AppStrings get _strings => AppStrings.of(_selected ?? AppLanguage.fr);

  /// Présente les trois langues à voix haute, une par une, en les mettant
  /// en avant à l'écran (le fɔngbè n'a pas de voix de synthèse : mp3 seulement).
  Future<void> _runGuidedSequence() async {
    final seq = ++_sequenceId;
    final audio = ref.read(audioGuideProvider);

    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted || seq != _sequenceId) return;

    if (_audio) {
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
      setState(() => _highlighted = lang);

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

      final played = _audio
          ? await audio.playPrompt(
              language: lang,
              assetKey: assetKey,
              fallbackText: fallback,
              enabled: true,
            )
          : false;
      if (!mounted || seq != _sequenceId) return;
      await Future<void>.delayed(Duration(milliseconds: played ? 180 : 650));
      if (!mounted || seq != _sequenceId) return;
    }

    if (mounted && seq == _sequenceId) setState(() => _highlighted = null);
  }

  Future<void> _select(AppLanguage lang) async {
    final seq = ++_sequenceId;
    final audio = ref.read(audioGuideProvider);
    await audio.stop();
    if (!mounted) return;
    setState(() {
      _selected = lang;
      _highlighted = null;
    });
    // Une fois la langue choisie, la question du guidage vocal est posée
    // dans cette langue (mp3 en fɔngbè quand il existera).
    if (_audio && seq == _sequenceId) {
      await audio.playPrompt(
        language: lang,
        assetKey: AudioAssetKeys.speakerPrompt,
        fallbackText: AppStrings.of(lang).speakerPromptVoice,
        enabled: true,
      );
    }
  }

  Future<void> _toggleAudio(bool value) async {
    _sequenceId++;
    if (!value) await ref.read(audioGuideProvider).stop();
    if (!mounted) return;
    setState(() {
      _audio = value;
      _highlighted = null;
    });
  }

  Future<void> _continue() async {
    final lang = _selected;
    if (lang == null || _saving) return;
    _sequenceId++;
    setState(() => _saving = true);
    await ref.read(audioGuideProvider).stop();

    final controller = ref.read(appPreferencesProvider.notifier);
    await controller.setLanguage(lang);
    await controller.setAudioEnabled(_audio, markConfigured: true);
    final prefs = await controller.ensureLoaded();
    if (!mounted) return;

    if (widget.fromSettings) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    } else if (!prefs.onboardingSeen) {
      context.go(AppRoutes.onboarding);
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _back() {
    ref.read(audioGuideProvider).stop();
    if (context.canPop()) {
      context.pop();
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
    final strings = _strings;
    final onPrimary = AppColors.textOnPrimary;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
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
                          onPressed: _back,
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: onPrimary,
                          ),
                        ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Réécouter les langues',
                        onPressed: _runGuidedSequence,
                        icon: Icon(Icons.replay_rounded, color: onPrimary),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        0,
                        AppSpacing.xl,
                        AppSpacing.xl,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'assets/images/logo_symbol_light.png',
                              height: 64,
                              semanticLabel: AppInfo.name,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              AppStrings.fr.chooseLanguageTitle,
                              textAlign: TextAlign.center,
                              style: textTheme.headlineLarge?.copyWith(
                                color: onPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            // NotoSans : caractères fon (ɔ, ɛ…) bien rendus.
                            Text(
                              '${AppStrings.fon.chooseLanguageTitle} · '
                              '${AppStrings.en.chooseLanguageTitle}',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: onPrimary.withValues(alpha: 0.82),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            for (final lang in AppLanguage.values) ...[
                              _LanguageCard(
                                language: lang,
                                selected: _selected == lang,
                                highlighted: _highlighted == lang,
                                onTap: () => _select(lang),
                              ),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            _VoiceGuideCard(
                              title: strings.voiceGuideTitle,
                              subtitle: _audio
                                  ? strings.voiceGuideOn
                                  : strings.voiceGuideOff,
                              value: _audio,
                              onChanged: _toggleAudio,
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            AnimatedOpacity(
                              opacity: _selected == null ? 0.55 : 1,
                              duration: const Duration(milliseconds: 200),
                              child: SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: _selected == null
                                      ? null
                                      : _continue,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.background,
                                    foregroundColor: AppColors.primaryDark,
                                    disabledBackgroundColor: onPrimary
                                        .withValues(alpha: 0.25),
                                    disabledForegroundColor: onPrimary,
                                    minimumSize: const Size.fromHeight(56),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.lg,
                                      ),
                                    ),
                                  ),
                                  iconAlignment: IconAlignment.end,
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                  label: Text(
                                    strings.continueAction,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: _selected == null
                                          ? onPrimary
                                          : AppColors.primaryDark,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              strings.shortDisclaimer,
                              textAlign: TextAlign.center,
                              style: textTheme.labelSmall?.copyWith(
                                color: onPrimary.withValues(alpha: 0.75),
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
    required this.selected,
    required this.highlighted,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected, highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final light = selected || highlighted;
    final badge = switch (language) {
      AppLanguage.fr => 'FR',
      AppLanguage.fon => 'FON',
      AppLanguage.en => 'EN',
    };
    final onPrimary = AppColors.textOnPrimary;

    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedScale(
        scale: highlighted ? 1.04 : 1.0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        child: Material(
          color: light
              ? AppColors.background
              : onPrimary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: selected
                      ? AppColors.accent
                      : onPrimary.withValues(alpha: light ? 0 : 0.35),
                  width: selected ? 2.5 : 1.2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: light
                          ? AppColors.primarySurface
                          : onPrimary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      badge,
                      style: textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: light ? AppColors.primaryDark : onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    // NotoSans (bodyLarge) pour bien rendre « ɔ » de Fɔngbè.
                    child: Text(
                      language.displayName,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: light ? AppColors.primaryDark : onPrimary,
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : highlighted
                          ? Icons.volume_up_rounded
                          : Icons.circle_outlined,
                      key: ValueKey('$selected$highlighted'),
                      color: selected
                          ? AppColors.primary
                          : highlighted
                          ? AppColors.accent
                          : onPrimary.withValues(alpha: 0.6),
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
}

/// Réglage du haut-parleur, sur le même écran que la langue.
class _VoiceGuideCard extends StatelessWidget {
  const _VoiceGuideCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onPrimary = AppColors.textOnPrimary;
    return Material(
      color: AppColors.shade.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: value
                      ? AppColors.accent
                      : onPrimary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  value ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  color: value ? AppColors.primaryDark : onPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: onPrimary.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: AppColors.primaryDark,
                activeTrackColor: AppColors.accent,
                inactiveThumbColor: onPrimary,
                inactiveTrackColor: onPrimary.withValues(alpha: 0.25),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
