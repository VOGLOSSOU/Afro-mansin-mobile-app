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
import '../../../preferences/data/app_preferences.dart';
import '../../../preferences/presentation/widgets/header_controls.dart';

/// Onboarding de première ouverture : présente le parcours réel de l'app
/// (accueil Maladie / Plantes / Pays, écoute, recherche, micro) puis la
/// phrase de sécurité. Chaque page est lue à voix haute si le guidage vocal
/// est activé (jamais de voix de synthèse pour le fɔngbè).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  static const pageCount = 4;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _images = [
    'assets/images/onboarding_1.jpg',
    'assets/images/onboarding_2.jpg',
    'assets/images/onboarding_3.jpg',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _speakPage(0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final image in _images) {
      precacheImage(AssetImage(image), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _speakPage(int page, {bool force = false}) async {
    final audio = ref.read(audioGuideProvider);
    final enabled = force || ref.read(audioEnabledProvider);
    final lang = ref.read(currentLanguageProvider);
    final strings = AppStrings.of(lang);
    if (page == OnboardingScreen.pageCount - 1) {
      await audio.playPrompt(
        language: lang,
        assetKey: AudioAssetKeys.safetyPhrase,
        fallbackText: strings.safetyPhrase,
        enabled: enabled,
      );
      return;
    }
    final text = switch (page) {
      0 => '${strings.onboardWelcomeTitle}. ${strings.onboardWelcomeBody}',
      1 => '${strings.onboardJourneyTitle}. ${strings.onboardJourneyBody}',
      _ => '${strings.onboardListenTitle}. ${strings.onboardListenBody}',
    };
    final locale = lang.ttsLocale;
    if (locale == null) {
      await audio.stop();
      return;
    }
    await audio.speakText(text, locale: locale, enabled: enabled);
  }

  void _onPageChanged(int page) {
    setState(() => _page = page);
    _speakPage(page);
  }

  void _next() {
    if (_page < OnboardingScreen.pageCount - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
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
    final last = _page == OnboardingScreen.pageCount - 1;

    final pages = <Widget>[
      _OnboardingPage(
        image: _images[0],
        title: strings.onboardWelcomeTitle,
        body: strings.onboardWelcomeBody,
      ),
      _OnboardingPage(
        image: _images[1],
        title: strings.onboardJourneyTitle,
        body: strings.onboardJourneyBody,
        features: [
          (Icons.medical_services_outlined, strings.diseaseTitle),
          (Icons.eco_outlined, strings.plantsTitle),
          (Icons.place_outlined, strings.countryTitle),
        ],
      ),
      _OnboardingPage(
        image: _images[2],
        title: strings.onboardListenTitle,
        body: strings.onboardListenBody,
        features: [
          (Icons.volume_up_rounded, strings.listenLabel),
          (Icons.search_rounded, strings.searchLabel),
          (Icons.mic_rounded, strings.speakLabel),
        ],
      ),
      _SafetyPage(
        strings: strings,
        showFonNotice: lang == AppLanguage.fon,
        onListen: () => _speakPage(OnboardingScreen.pageCount - 1, force: true),
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Stack(
          children: [
            PageView(
              controller: _controller,
              onPageChanged: _onPageChanged,
              children: pages,
            ),
            // En-tête commun, au-dessus des photos.
            SafeArea(
              child: Padding(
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
                    if (!last)
                      TextButton(
                        onPressed: _finish,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textOnPrimary,
                        ),
                        child: Text(strings.skipAction),
                      ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  child: Row(
                    children: [
                      _Dots(count: OnboardingScreen.pageCount, index: _page),
                      const SizedBox(width: AppSpacing.lg),
                      // Flexible : le bouton se resserre sur petit écran ou
                      // avec un texte agrandi, sans déborder.
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: _next,
                            style: FilledButton.styleFrom(
                              backgroundColor: last
                                  ? AppColors.secondary
                                  : AppColors.primary,
                              minimumSize: const Size(0, 54),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xl,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.full,
                                ),
                              ),
                            ),
                            iconAlignment: IconAlignment.end,
                            icon: Icon(
                              last
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                            ),
                            label: Text(
                              last ? strings.startAction : strings.nextAction,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ],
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

/// Grande photo en haut qui se fond dans le fond crème, puis le texte.
class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.image,
    required this.title,
    required this.body,
    this.features = const [],
  });

  final String image, title, body;
  final List<(IconData, String)> features;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight = constraints.maxHeight * 0.56;
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: imageHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: AppColors.primary),
                      ),
                      // Assombrit le haut (lisibilité de l'en-tête) et fond
                      // le bas de la photo dans le crème de l'app.
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0, 0.22, 0.72, 1],
                            colors: [
                              Color(0x8C15100B),
                              Color(0x0015100B),
                              Color(0x00FAF6EE),
                              AppColors.background,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    120,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 3,
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        title,
                        style: textTheme.headlineLarge?.copyWith(
                          color: AppColors.primaryDark,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        body,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      if (features.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xl),
                        Row(
                          children: [
                            for (final (icon, label) in features) ...[
                              Expanded(
                                child: _FeatureTile(icon: icon, label: label),
                              ),
                              if (label != features.last.$2)
                                const SizedBox(width: AppSpacing.sm),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Rappel visuel d'une entrée réelle de l'app (mêmes icônes que l'accueil).
class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      vertical: AppSpacing.md,
      horizontal: AppSpacing.sm,
    ),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primarySurface,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(color: AppColors.textPrimary),
        ),
      ],
    ),
  );
}

/// Dernière page : la phrase de sécurité, lue à voix haute.
class _SafetyPage extends StatelessWidget {
  const _SafetyPage({
    required this.strings,
    required this.showFonNotice,
    required this.onListen,
  });

  final AppStrings strings;
  final bool showFonNotice;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: constraints.maxHeight * 0.34,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.primaryDark, AppColors.primary],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(AppRadius.xl * 1.5),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Image.asset(
                          'assets/images/logo_symbol_light.png',
                          height: 104,
                          semanticLabel: AppInfo.name,
                        ),
                        Positioned(
                          right: -18,
                          bottom: -6,
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary,
                                width: 3,
                              ),
                            ),
                            child: const Icon(
                              Icons.health_and_safety_rounded,
                              color: AppColors.primaryDark,
                              size: 26,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                  120,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Titre avec « Réécouter » à côté : rien ne passe sous la
                    // barre du bas, même sur un petit écran.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            strings.safetyTitle,
                            style: textTheme.headlineLarge?.copyWith(
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: strings.listenAgain,
                          onPressed: onListen,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primarySurface,
                            foregroundColor: AppColors.primaryDark,
                          ),
                          icon: const Icon(Icons.volume_up_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      strings.safetyShortHint,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    // Encadré de la phrase de sécurité : carte entière, sans liseré.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        strings.safetyPhrase,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.textPrimary,
                          height: 1.5,
                        ),
                      ),
                    ),
                    if (showFonNotice) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        strings.fonDraftNotice,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});
  final int count, index;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(right: AppSpacing.xs + 2),
          width: i == index ? 26 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: i == index ? AppColors.primary : AppColors.border,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
        ),
    ],
  );
}
