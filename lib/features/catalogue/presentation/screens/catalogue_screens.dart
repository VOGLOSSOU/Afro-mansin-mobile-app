import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_widgets.dart';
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
      narration: strings.chooseCountrySubtitle,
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
    // Une seule lecture, dès l'ouverture : pendant le chargement du pays, en
    // erreur comme une fois la liste affichée (pas de double lecture).
    return ScreenNarration(
      text: sectionNarration(section, strings),
      locale: strings.ttsLocale,
      child: _content(context, ref, selection, strings, title),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<Country?> selection,
    CatalogueStrings strings,
    String title,
  ) {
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
              narrate: false,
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
    this.narrate = true,
  });
  final CatalogueSection section;
  final int countryId;
  final String countryName;
  final bool allowCountryChange;

  /// Faux quand la page parente lit déjà la consigne (SelectedEntriesScreen).
  final bool narrate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    if (section == CatalogueSection.vitamines) {
      final provider = vitaminsProvider(countryId);
      return CataloguePage(
        title: strings.sectionLabel(section),
        narration: narrate ? strings.vitaminsSubtitle : null,
        actions: allowCountryChange ? const [CountrySelector()] : null,
        child: CatalogueAsync(
          value: ref.watch(provider),
          retry: () => ref.read(provider.notifier).reload(),
          builder: (items) => CatalogueList<Vitamin>(
            items: items,
            title: countryName,
            country: countryName,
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
    if (section == CatalogueSection.maladies) {
      // Maquette : une seule entrée Maladie, urgences comprises (signalées en rouge).
      final provider = countryConditionsProvider(countryId);
      return CataloguePage(
        title: strings.sectionLabel(section),
        narration: narrate ? strings.diseasesSubtitle : null,
        actions: allowCountryChange ? const [CountrySelector()] : null,
        child: CatalogueAsync(
          value: ref.watch(provider),
          retry: () => ref.read(provider.notifier).reload(),
          builder: (items) => CatalogueList<Condition>(
            items: [...items]
              ..sort(
                (a, b) =>
                    normalizeSearch(a.name).compareTo(normalizeSearch(b.name)),
              ),
            title: countryName,
            country: countryName,
            subtitle: strings.diseasesSubtitle,
            searchLabel: strings.searchDisease,
            searchText: (c) => c.name,
            emptyMessage: strings.noDiseases,
            refresh: () => ref.read(provider.notifier).reload(),
            itemBuilder: (condition) => CatalogueTile(
              title: condition.name,
              emergency: condition.isEmergency,
              icon: condition.isEmergency
                  ? Icons.emergency_outlined
                  : Icons.healing_rounded,
              onTap: () => context.push(
                CatalogueRoutes.condition(condition.id, countryId),
              ),
            ),
          ),
        ),
      );
    }
    const emergency = true;
    final provider = conditionsProvider((
      countryId: countryId,
      emergency: emergency,
    ));
    return CataloguePage(
      title: strings.sectionLabel(section),
      narration: narrate ? strings.emergenciesSubtitle : null,
      actions: allowCountryChange ? const [CountrySelector()] : null,
      child: CatalogueAsync(
        value: ref.watch(provider),
        retry: () => ref.read(provider.notifier).reload(),
        builder: (items) => CatalogueList<Condition>(
          items: items,
          title: countryName,
          country: countryName,
          subtitle: strings.emergenciesSubtitle,
          searchLabel: strings.searchEmergency,
          searchText: (c) => c.name,
          emptyMessage: strings.noEmergencies,
          refresh: () => ref.read(provider.notifier).reload(),
          itemBuilder: (condition) => CatalogueTile(
            title: condition.name,
            emergency: emergency,
            icon: Icons.emergency_outlined,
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
    final value = ref.watch(provider);
    return CataloguePage(
      title: strings.informationTitle,
      showDisclaimer: false,
      // Lu dès que la maladie est chargée : son nom, l'essentiel, ses plantes.
      narration: value.asData == null
          ? ''
          : conditionNarration(value.asData!.value, strings),
      child: CatalogueAsync(
        value: value,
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
    final value = ref.watch(provider);
    final vitamin = value.asData?.value;
    return CataloguePage(
      title: strings.plantSourcesTitle,
      narration: vitamin == null
          ? ''
          : joinSpoken([
              vitamin.name,
              if (vitamin.plants.isNotEmpty)
                '${strings.plantSourcesSection} : '
                    '${vitamin.plants.map((p) => p.name).join(', ')}',
            ]),
      child: CatalogueAsync(
        value: value,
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
    final value = ref.watch(provider);
    final link = value.asData?.value;
    return CataloguePage(
      title: strings.methodTitle,
      showDisclaimer: false,
      // Premiers secours : le geste est lu dès l'ouverture.
      narration: link == null
          ? ''
          : joinSpoken([
              link.method?.name ?? strings.nonPlantMethod,
              link.description ?? link.method?.description,
            ]),
      child: CatalogueAsync(
        value: value,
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

/// Recherche de la maquette : plantes (nom français, scientifique, noms
/// locaux) et maladies du pays sélectionné, dans les données déjà publiques.
class PlantSearchScreen extends ConsumerStatefulWidget {
  const PlantSearchScreen({super.key});

  @override
  ConsumerState<PlantSearchScreen> createState() => _PlantSearchScreenState();
}

class _PlantSearchScreenState extends ConsumerState<PlantSearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(catalogueStringsProvider);
    final country = ref.watch(selectedCountryProvider).asData?.value;
    final conditions = country == null
        ? const <Condition>[]
        : ref.watch(countryConditionsProvider(country.id)).asData?.value ??
              const <Condition>[];
    final recipes = ref.watch(allRecipesProvider).asData?.value;

    return CataloguePage(
      title: strings.searchTitle,
      showSearchBar: false,
      narration: strings.searchStart,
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
        builder: (plants) {
          final query = normalizeSearch(_query.trim());
          final matchingConditions = query.isEmpty
              ? const <Condition>[]
              : conditions
                    .where((c) => normalizeSearch(c.name).contains(query))
                    .toList();
          final matchingPlants = query.isEmpty
              ? const <Plant>[]
              : plants
                    .where(
                      (p) => normalizeSearch(
                        '${p.name} ${p.scientificName} '
                        '${p.localNames.map((n) => n.name).join(' ')}',
                      ).contains(query),
                    )
                    .toList();
          final total = matchingConditions.length + matchingPlants.length;
          final textTheme = Theme.of(context).textTheme;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              TextField(
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  labelText: strings.searchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (query.isEmpty)
                Text(strings.searchStart, style: textTheme.bodyLarge)
              else ...[
                Text(strings.resultsCount(total), style: textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.md),
                if (total == 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xl,
                    ),
                    child: Text(
                      strings.noSearchResults,
                      style: textTheme.bodyLarge,
                    ),
                  ),
                if (matchingConditions.isNotEmpty) ...[
                  Text(
                    strings.searchDiseasesSection,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final condition in matchingConditions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: CatalogueTile(
                        title: condition.name,
                        emergency: condition.isEmergency,
                        icon: condition.isEmergency
                            ? Icons.emergency_outlined
                            : Icons.healing_rounded,
                        onTap: () => context.push(
                          CatalogueRoutes.condition(
                            condition.id,
                            condition.countryId,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (matchingPlants.isNotEmpty) ...[
                  Text(
                    strings.searchPlantsSection,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final plant in matchingPlants)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: PlantTile(
                        plant: plant,
                        // Avec une recette du pays, la fiche montre le
                        // narratif, la préparation et la posologie.
                        onTap: () => context.push(
                          CatalogueRoutes.plant(
                            plant.id,
                            recipeId: recipes == null
                                ? null
                                : recipeIdForPlant(
                                    recipes,
                                    plant.id,
                                    country?.id,
                                  ),
                            countryId: country?.id,
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Assemble des morceaux de texte à lire, en ignorant les vides.
String joinSpoken(List<String?> parts) => parts
    .whereType<String>()
    .map((p) => p.trim())
    .where((p) => p.isNotEmpty)
    .map((p) => p.endsWith('.') ? p : '$p.')
    .join(' ');

/// Ce que l'écran d'une maladie lit à l'ouverture.
String conditionNarration(Condition condition, CatalogueStrings strings) {
  final plants = [
    for (final r in condition.recipes)
      if (r.plant != null) r.plant!.name,
  ];
  return joinSpoken([
    condition.name,
    if (condition.isEmergency && condition.hygiene != null)
      '${strings.knowFirst} : ${condition.hygiene}',
    if (plants.isNotEmpty) '${strings.proposedPlants} : ${plants.join(', ')}',
  ]);
}

/// Consigne lue à l'ouverture d'une rubrique.
String sectionNarration(CatalogueSection section, CatalogueStrings strings) =>
    switch (section) {
      CatalogueSection.maladies => strings.diseasesSubtitle,
      CatalogueSection.urgences => strings.emergenciesSubtitle,
      CatalogueSection.vitamines => strings.vitaminsSubtitle,
    };
