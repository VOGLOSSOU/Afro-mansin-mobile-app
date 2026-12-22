import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../../../core/audio/audio_widgets.dart';
import '../../../preferences/data/app_preferences.dart';
import '../../domain/catalogue.dart';
import '../catalogue_routes.dart';
import '../catalogue_strings.dart';
import '../controllers/catalogue_providers.dart';
import '../controllers/country_selection.dart';
import '../widgets/catalogue_widgets.dart';

/// Pays affichés par la maquette, y compris ceux qui n'ont pas encore de
/// données (grisés, « bientôt »). Les pays de l'API absents de cette liste
/// sont ajoutés.
const maquetteCountries = [
  'Algérie',
  'Bénin',
  'Burkina Faso',
  'Cameroun',
  'Côte d\'Ivoire',
  'Ghana',
  'Guinée',
  'Mali',
  'Maroc',
  'Niger',
  'Nigéria',
  'Sénégal',
  'Togo',
  'Tunisie',
  'Zambie',
];

/// Une ligne de l'écran Pays : un nom, et le pays de l'API s'il existe.
typedef CountryEntry = ({String name, Country? country, int plants});

List<CountryEntry> countryEntries(
  List<Country> apiCountries,
  Map<int, int> plantCounts,
) {
  final byName = {
    for (final c in apiCountries) normalizeSearch(c.name.trim()): c,
  };
  final names = <String>[
    ...maquetteCountries,
    for (final c in apiCountries)
      if (!maquetteCountries.any(
        (m) => normalizeSearch(m) == normalizeSearch(c.name.trim()),
      ))
        c.name.trim(),
  ]..sort((a, b) => normalizeSearch(a).compareTo(normalizeSearch(b)));
  return [
    for (final name in names)
      () {
        final country = byName[normalizeSearch(name)];
        return (
          name: country?.name ?? name,
          country: country,
          plants: country == null ? 0 : plantCounts[country.id] ?? 0,
        );
      }(),
  ];
}

class CountryPickerScreen extends ConsumerWidget {
  const CountryPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    final countries = ref.watch(countriesProvider);
    final recipes = ref.watch(allRecipesProvider);
    final selectedId = ref.watch(selectedCountryProvider).asData?.value?.id;

    Future<void> pick(Country country) async {
      final saved = await ref
          .read(countryPreferenceProvider.notifier)
          .select(country);
      if (!context.mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.countryNotSaved)));
      }
      // Comme la maquette : le nom du pays choisi est dit à voix haute.
      ref
          .read(audioGuideProvider)
          .speakText(
            country.name,
            locale: catalogueContentLocale,
            enabled:
                ref.read(audioEnabledProvider) &&
                ref.read(currentLanguageProvider).supportsTtsFallback,
          );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(CatalogueRoutes.home);
      }
    }

    return CataloguePage(
      title: strings.countryScreenTitle,
      child: CatalogueAsync<List<Country>>(
        value: countries,
        retry: () => ref.read(countriesProvider.notifier).reload(),
        builder: (items) {
          // Sans le décompte des plantes, la liste reste utilisable : chaque
          // pays de l'API est alors proposé, sans badge.
          final counts = recipes.asData == null
              ? null
              : plantCountByCountry(recipes.asData!.value);
          final entries = countryEntries(items, counts ?? const {});
          return ScreenNarration(
            text: strings.chooseCountryIntro,
            locale: strings.ttsLocale,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                CatalogueHeading(
                  title: strings.chooseCountryHeading,
                  subtitle: strings.chooseCountryIntro,
                ),
                const SizedBox(height: AppSpacing.xl),
                for (final entry in entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _CountryTile(
                      entry: entry,
                      selected:
                          entry.country != null &&
                          entry.country!.id == selectedId,
                      available:
                          entry.country != null &&
                          (counts == null || entry.plants > 0),
                      badge: counts == null || entry.country == null
                          ? null
                          : strings.plantCount(entry.plants),
                      comingSoon: strings.countryComingSoon,
                      onTap: entry.country == null
                          ? null
                          : () => pick(entry.country!),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CountryTile extends StatelessWidget {
  const _CountryTile({
    required this.entry,
    required this.selected,
    required this.available,
    required this.badge,
    required this.comingSoon,
    required this.onTap,
  });
  final CountryEntry entry;
  final bool selected, available;
  final String? badge;
  final String comingSoon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Opacity(
      opacity: available ? 1 : 0.5,
      child: Material(
        color: selected ? AppColors.primarySurface : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: available ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.place_outlined,
                  color: available
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  size: 28,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.name, style: textTheme.titleMedium),
                      if (!available)
                        Text(comingSoon, style: textTheme.bodyMedium),
                    ],
                  ),
                ),
                if (available && badge != null)
                  Text(
                    '$badge 🌿',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.primaryDark,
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

/// Toutes les plantes du pays sélectionné (bouton « Plantes » de l'accueil).
class CountryPlantsScreen extends ConsumerWidget {
  const CountryPlantsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    final selection = ref.watch(selectedCountryProvider);
    return CataloguePage(
      title: strings.countryPlantsTitle,
      child: CatalogueAsync<Country?>(
        value: selection,
        retry: () => ref.read(countriesProvider.notifier).reload(),
        builder: (country) {
          if (country == null) {
            return CatalogueMessage(
              title: strings.noCountryTitle,
              message: strings.noCountryMessage,
            );
          }
          return CatalogueAsync<List<Recipe>>(
            value: ref.watch(allRecipesProvider),
            retry: () => ref.read(allRecipesProvider.notifier).reload(),
            builder: (recipes) => CatalogueList<CountryPlant>(
              items: plantsForCountry(recipes, country.id),
              title: country.name,
              subtitle: strings.countryPlantsIntro,
              searchLabel: strings.plantNameLabel,
              searchText: (p) => '${p.plant.name} ${p.plant.scientificName}',
              emptyMessage: strings.noCountryPlants,
              refresh: () => ref.read(allRecipesProvider.notifier).reload(),
              itemBuilder: (p) => PlantTile(
                plant: p.plant,
                onTap: () => context.push(
                  CatalogueRoutes.plant(
                    p.plant.id,
                    recipeId: p.recipeId,
                    countryId: country.id,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
