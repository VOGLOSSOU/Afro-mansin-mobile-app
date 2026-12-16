import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../../../core/i18n/app_strings.dart';
import '../../../../core/utils/app_info.dart';
import '../../../../core/widgets/medical_disclaimer.dart';
import '../../../catalogue/domain/catalogue.dart';
import '../../../catalogue/presentation/catalogue_routes.dart';
import '../../../catalogue/presentation/controllers/country_selection.dart';
import '../../../catalogue/presentation/widgets/country_selector.dart';
import '../../../preferences/data/app_preferences.dart';
import '../../../preferences/presentation/widgets/header_controls.dart';
import '../widgets/home_entry_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(audioEnabledProvider)) {
        final lang = ref.read(currentLanguageProvider);
        final strings = AppStrings.of(lang);
        ref
            .read(audioGuideProvider)
            .playPrompt(
              language: lang,
              assetKey: AudioAssetKeys.homeIntro,
              fallbackText: strings.homeIntroVoice,
              enabled: true,
            );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final country = ref.watch(selectedCountryProvider).asData?.value;
    final lang = ref.watch(currentLanguageProvider);
    final strings = AppStrings.of(lang);

    void open(CatalogueSection section) {
      ref.read(audioGuideProvider).stop();
      if (country != null) {
        context.push(CatalogueRoutes.section(section));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.chooseCountryPrompt)));
      }
    }

    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            Row(
              children: [
                Image.asset('assets/images/logo_symbol.png', height: 32),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    AppInfo.name,
                    style: textTheme.headlineMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SpeakerToggleButton(),
                const LanguageHeaderButton(),
                const CountrySelector(),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    strings.homeHeading,
                    style: textTheme.headlineLarge,
                  ),
                ),
                IconButton(
                  tooltip: strings.listenAgain,
                  onPressed: () {
                    ref
                        .read(audioGuideProvider)
                        .playPrompt(
                          language: lang,
                          assetKey: AudioAssetKeys.homeIntro,
                          fallbackText: strings.homeIntroVoice,
                          enabled: true,
                        );
                  },
                  icon: const Icon(
                    Icons.volume_up_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _SearchBar(
                    label: strings.searchPlaceholder,
                    onTap: () {
                      ref.read(audioGuideProvider).stop();
                      context.push(CatalogueRoutes.search);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _VoiceShortcutButton(
                  tooltip: strings.voiceSearchTooltip,
                  onTap: () {
                    ref.read(audioGuideProvider).stop();
                    context.push(CatalogueRoutes.voice);
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            HomeEntryCard(
              icon: Icons.medical_services_outlined,
              color: AppColors.primary,
              title: strings.diseaseTitle,
              subtitle: strings.diseaseSubtitle,
              onTap: () => open(CatalogueSection.maladies),
            ),
            const SizedBox(height: AppSpacing.md),
            HomeEntryCard(
              icon: Icons.health_and_safety_outlined,
              color: AppColors.danger,
              title: strings.emergenciesTitle,
              subtitle: strings.emergenciesSubtitle,
              onTap: () => open(CatalogueSection.urgences),
            ),
            const SizedBox(height: AppSpacing.md),
            HomeEntryCard(
              icon: Icons.spa_outlined,
              color: AppColors.secondary,
              title: strings.vitaminsTitle,
              subtitle: strings.vitaminsSubtitle,
              onTap: () => open(CatalogueSection.vitamines),
            ),
            const SizedBox(height: AppSpacing.lg),
            const MedicalDisclaimer(),
          ],
        ),
      ),
    );
  }
}

/// Ouvre la recherche locale dans le catalogue public.
class _SearchBar extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SearchBar({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoiceShortcutButton extends StatelessWidget {
  const _VoiceShortcutButton({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: const SizedBox(
            width: 54,
            height: 54,
            child: Icon(
              Icons.mic_rounded,
              color: AppColors.textOnPrimary,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}
