import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/medical_disclaimer.dart';
import '../../domain/catalogue.dart';
import '../catalogue_routes.dart';
import '../catalogue_strings.dart';
import '../controllers/catalogue_providers.dart';
import '../controllers/country_selection.dart';
import '../widgets/country_selector.dart';
import '../widgets/catalogue_widgets.dart';

class CountriesScreen extends ConsumerWidget {
  const CountriesScreen({super.key, required this.section});
  final CatalogueSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    return CataloguePage(
      title: strings.sectionLabel(section),
      child: CatalogueAsync(
        value: ref.watch(countriesProvider),
        retry: () => ref.read(countriesProvider.notifier).reload(),
        builder: (countries) => CatalogueList<Country>(
          items: countries,
          title: strings.chooseCountryTitle,
          subtitle: strings.chooseCountrySubtitle,
          searchLabel: strings.searchCountry,
          searchText: (c) => c.name,
          emptyMessage: strings.noCountries,
          refresh: () => ref.read(countriesProvider.notifier).reload(),
          itemBuilder: (country) => CatalogueTile(
            title: country.name,
            icon: Icons.public_rounded,
            onTap: () => context.push(
              CatalogueRoutes.entries(section, country.id, country.name),
            ),
          ),
        ),
      ),
    );
  }
}

/// Les routes principales suivent le pays global, sans étape de choix répétée.
class SelectedEntriesScreen extends ConsumerWidget {
  const SelectedEntriesScreen({super.key, required this.section});
  final CatalogueSection section;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(selectedCountryProvider);
    final strings = ref.watch(catalogueStringsProvider);
    final title = strings.sectionLabel(section);
    return selection.when(
      data: (country) => country == null
          ? CataloguePage(
              title: title,
              child: CatalogueMessage(
                title: strings.noCountryTitle,
                message: strings.noCountryMessage,
              ),
            )
          : EntriesScreen(
              key: ValueKey(country.id),
              section: section,
              countryId: country.id,
              countryName: country.name,
              allowCountryChange: true,
            ),
      loading: () => CataloguePage(
        title: title,
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => CataloguePage(
        title: title,
        child: CatalogueAsync<Country?>(
          value: selection,
          retry: () => ref.read(countriesProvider.notifier).reload(),
          builder: (_) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class EntriesScreen extends ConsumerWidget {
  const EntriesScreen({
    super.key,
    required this.section,
    required this.countryId,
    required this.countryName,
    this.allowCountryChange = false,
  });
  final CatalogueSection section;
  final int countryId;
  final String countryName;
  final bool allowCountryChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    if (section == CatalogueSection.vitamines) {
      final provider = vitaminsProvider(countryId);
      return CataloguePage(
        title: strings.sectionLabel(section),
        actions: allowCountryChange ? const [CountrySelector()] : null,
        child: CatalogueAsync(
          value: ref.watch(provider),
          retry: () => ref.read(provider.notifier).reload(),
          builder: (items) => CatalogueList<Vitamin>(
            items: items,
            title: countryName,
            subtitle: strings.vitaminsSubtitle,
            searchLabel: strings.searchVitamin,
            searchText: (v) => v.name,
            emptyMessage: strings.noVitamins,
            refresh: () => ref.read(provider.notifier).reload(),
            itemBuilder: (vitamin) => CatalogueTile(
              title: vitamin.name,
              icon: Icons.spa_outlined,
              onTap: () =>
                  context.push(CatalogueRoutes.vitamin(vitamin.id, countryId)),
            ),
          ),
        ),
      );
    }
    final emergency = section == CatalogueSection.urgences;
    final provider = conditionsProvider((
      countryId: countryId,
      emergency: emergency,
    ));
    return CataloguePage(
      title: strings.sectionLabel(section),
      actions: allowCountryChange ? const [CountrySelector()] : null,
      child: CatalogueAsync(
        value: ref.watch(provider),
        retry: () => ref.read(provider.notifier).reload(),
        builder: (items) => CatalogueList<Condition>(
          items: items,
          title: countryName,
          subtitle: emergency
              ? strings.emergenciesSubtitle
              : strings.diseasesSubtitle,
          searchLabel: emergency
              ? strings.searchEmergency
              : strings.searchDisease,
          searchText: (c) => c.name,
          emptyMessage: emergency ? strings.noEmergencies : strings.noDiseases,
          refresh: () => ref.read(provider.notifier).reload(),
          itemBuilder: (condition) => CatalogueTile(
            title: condition.name,
            emergency: emergency,
            icon: emergency ? Icons.emergency_outlined : Icons.healing_rounded,
            onTap: () => context.push(
              CatalogueRoutes.condition(condition.id, countryId),
            ),
          ),
        ),
      ),
    );
  }
}

class ConditionScreen extends ConsumerWidget {
  const ConditionScreen({super.key, required this.id, required this.countryId});
  final int id, countryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = conditionProvider(id);
    final strings = ref.watch(catalogueStringsProvider);
    return CataloguePage(
      title: strings.informationTitle,
      showDisclaimer: false,
      child: CatalogueAsync(
        value: ref.watch(provider),
        retry: () => ref.invalidate(provider),
        builder: (condition) => RefreshIndicator(
          onRefresh: () async {
            try {
              ref.invalidate(provider);
              await ref.read(provider.future);
            } catch (_) {
              // L’erreur est présentée par CatalogueAsync, pas comme erreur de geste.
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              CatalogueHeading(
                title: condition.name,
                subtitle: condition.countryName ?? strings.informationByCountry,
                emergency: condition.isEmergency,
              ),
              const SizedBox(height: AppSpacing.lg),
              const ContentLanguageNotice(),
              if (condition.isEmergency) const MedicalNotice(emergency: true),
              CatalogueTextSection(
                title: condition.isEmergency
                    ? strings.knowFirst
                    : strings.hygieneRules,
                text: condition.hygiene,
                warning: condition.isEmergency,
              ),
              if (condition.recipes.isNotEmpty) ...[
                Text(
                  strings.proposedPlants,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final recipe in condition.recipes)
                  if (recipe.plant != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: PlantTile(
                        plant: recipe.plant!,
                        onTap: () => context.push(
                          CatalogueRoutes.plant(
                            recipe.plantId,
                            recipeId: recipe.id,
                            countryId: condition.countryId,
                          ),
                        ),
                      ),
                    ),
              ],
              if (condition.methods.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  strings.nonPlantMethods,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final method in condition.methods)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: CatalogueTile(
                      title: method.method?.name ?? strings.openMethod,
                      icon: Icons.health_and_safety_outlined,
                      emergency: condition.isEmergency,
                      onTap: () => context.push(
                        CatalogueRoutes.method(condition.id, method.methodId),
                      ),
                    ),
                  ),
              ],
              if (condition.recipes.isEmpty && condition.methods.isEmpty)
                CatalogueTextSection(
                  title: strings.comingSoonTitle,
                  text: strings.comingSoonMessage,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class VitaminScreen extends ConsumerWidget {
  const VitaminScreen({super.key, required this.id, required this.countryId});
  final int id, countryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = vitaminProvider(id);
    final strings = ref.watch(catalogueStringsProvider);
    return CataloguePage(
      title: strings.plantSourcesTitle,
      child: CatalogueAsync(
        value: ref.watch(provider),
        retry: () => ref.invalidate(provider),
        builder: (vitamin) => RefreshIndicator(
          onRefresh: () async {
            try {
              ref.invalidate(provider);
              await ref.read(provider.future);
            } catch (_) {
              // L’erreur est présentée par CatalogueAsync, pas comme erreur de geste.
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              CatalogueHeading(
                title: vitamin.name,
                subtitle:
                    '${vitamin.countryName ?? strings.yourCountry} · ${strings.plantSourcesTitle}',
              ),
              const SizedBox(height: AppSpacing.xl),
              const ContentLanguageNotice(),
              CatalogueTextSection(
                title: strings.plantSourcesSection,
                text: strings.plantSourcesText,
              ),
              if (vitamin.plants.isEmpty) Text(strings.noPlantSources),
              for (final plant in vitamin.plants)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: PlantTile(
                    plant: plant,
                    onTap: () => context.push(
                      CatalogueRoutes.plant(
                        plant.id,
                        countryId: vitamin.countryId,
                        vitamin: true,
                      ),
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

class MethodScreen extends ConsumerWidget {
  const MethodScreen({
    super.key,
    required this.conditionId,
    required this.methodId,
  });
  final int conditionId, methodId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = methodProvider((
      conditionId: conditionId,
      methodId: methodId,
    ));
    final strings = ref.watch(catalogueStringsProvider);
    return CataloguePage(
      title: strings.methodTitle,
      showDisclaimer: false,
      child: CatalogueAsync(
        value: ref.watch(provider),
        retry: () => ref.invalidate(provider),
        builder: (link) => RefreshIndicator(
          onRefresh: () async {
            try {
              ref.invalidate(provider);
              await ref.read(provider.future);
            } catch (_) {
              // L’erreur est présentée par CatalogueAsync, pas comme erreur de geste.
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              CatalogueHeading(
                title: link.method?.name ?? strings.nonPlantMethod,
                subtitle: link.condition?.name ?? strings.firstAid,
                emergency: true,
              ),
              const SizedBox(height: AppSpacing.xl),
              const ContentLanguageNotice(),
              const MedicalNotice(emergency: true),
              CatalogueTextSection(
                title: strings.instructions,
                text: link.description ?? link.method?.description,
                showMissing: true,
              ),
              if (link.description != null &&
                  link.method?.description != null &&
                  link.description != link.method?.description)
                CatalogueTextSection(
                  title: strings.generalInformation,
                  text: link.method?.description,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlantSearchScreen extends ConsumerWidget {
  const PlantSearchScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    return CataloguePage(
      title: strings.searchTitle,
      actions: [
        IconButton(
          tooltip: strings.voiceTitle,
          onPressed: () => context.push(CatalogueRoutes.voice),
          icon: const Icon(Icons.mic_rounded, color: AppColors.primaryDark),
        ),
      ],
      child: CatalogueAsync(
        value: ref.watch(plantsProvider),
        retry: () => ref.read(plantsProvider.notifier).reload(),
        builder: (plants) => CatalogueList<Plant>(
          items: plants,
          title: strings.findPlant,
          subtitle: strings.findPlantSubtitle,
          searchLabel: strings.plantNameLabel,
          searchText: (p) =>
              '${p.name} ${p.scientificName} ${p.localNames.map((n) => n.name).join(' ')}',
          emptyMessage: strings.noPlants,
          refresh: () => ref.read(plantsProvider.notifier).reload(),
          itemBuilder: (p) => PlantTile(
            plant: p,
            onTap: () => context.push(CatalogueRoutes.plant(p.id)),
          ),
        ),
      ),
    );
  }
}
