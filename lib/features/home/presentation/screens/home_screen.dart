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
import '../../../catalogue/presentation/widgets/search_shortcut_bar.dart';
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

    void open(String route, {bool needsCountry = true}) {
      ref.read(audioGuideProvider).stop();
      if (country != null || !needsCountry) {
        context.push(route);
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
            const SearchShortcutBar(),
            const SizedBox(height: AppSpacing.xl),
            // Accueil de la maquette : Maladie / Plantes / Pays.
            HomeEntryCard(
              icon: Icons.medical_services_outlined,
              color: AppColors.primary,
              title: strings.diseaseTitle,
              subtitle: strings.diseaseSubtitle,
              onTap: () =>
                  open(CatalogueRoutes.section(CatalogueSection.maladies)),
            ),
            const SizedBox(height: AppSpacing.md),
            HomeEntryCard(
              icon: Icons.eco_outlined,
              color: AppColors.primary,
              title: strings.plantsTitle,
              subtitle: strings.plantsSubtitle,
              onTap: () => open(CatalogueRoutes.countryPlants),
            ),
            const SizedBox(height: AppSpacing.md),
            HomeEntryCard(
              icon: Icons.place_outlined,
              color: AppColors.secondary,
              title: country?.name ?? strings.countryTitle,
              subtitle: strings.countrySubtitle,
              onTap: () =>
                  open(CatalogueRoutes.countryPicker, needsCountry: false),
            ),
            const SizedBox(height: AppSpacing.lg),
            const MedicalDisclaimer(),
          ],
        ),
      ),
    );
  }
}
