import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/catalogue_repository.dart';
import '../../domain/catalogue.dart';

/// Les listes peuvent être rafraîchies/recherchées sans cache persistant.
class CatalogueListController<T> extends StateNotifier<AsyncValue<List<T>>> {
  CatalogueListController(this._load) : super(const AsyncLoading()) {
    reload();
  }
  final Future<List<T>> Function() _load;
  int _generation = 0;

  Future<void> reload() async {
    final generation = ++_generation;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(_load);
    if (mounted && generation == _generation) state = result;
  }
}

final countriesProvider =
    StateNotifierProvider.autoDispose<
      CatalogueListController<Country>,
      AsyncValue<List<Country>>
    >(
      (ref) => CatalogueListController(
        ref.watch(catalogueRepositoryProvider).countries,
      ),
    );

final plantsProvider =
    StateNotifierProvider.autoDispose<
      CatalogueListController<Plant>,
      AsyncValue<List<Plant>>
    >(
      (ref) => CatalogueListController(
        ref.watch(catalogueRepositoryProvider).plants,
      ),
    );

/// Recettes de tout le catalogue, chargées une fois par session (pas de cache
/// persistant) : elles donnent les plantes de chaque pays.
final allRecipesProvider =
    StateNotifierProvider<
      CatalogueListController<Recipe>,
      AsyncValue<List<Recipe>>
    >(
      (ref) => CatalogueListController(
        ref.watch(catalogueRepositoryProvider).recipes,
      ),
    );

/// Une plante proposée dans un pays, avec la recette à ouvrir pour sa fiche.
typedef CountryPlant = ({Plant plant, int recipeId});

/// Plantes distinctes ayant au moins une recette dans le pays, triées par nom.
List<CountryPlant> plantsForCountry(List<Recipe> recipes, int countryId) {
  final byPlant = <int, CountryPlant>{};
  for (final recipe in recipes) {
    final plant = recipe.plant;
    if (plant == null || recipe.condition?.countryId != countryId) continue;
    byPlant.putIfAbsent(plant.id, () => (plant: plant, recipeId: recipe.id));
  }
  final result = byPlant.values.toList()
    ..sort((a, b) => a.plant.name.compareTo(b.plant.name));
  return result;
}

/// Nombre de plantes distinctes par pays (identifiant API du pays).
Map<int, int> plantCountByCountry(List<Recipe> recipes) {
  final plants = <int, Set<int>>{};
  for (final recipe in recipes) {
    final countryId = recipe.condition?.countryId;
    if (countryId == null) continue;
    plants.putIfAbsent(countryId, () => <int>{}).add(recipe.plantId);
  }
  return {for (final e in plants.entries) e.key: e.value.length};
}

/// Recette à ouvrir pour une plante dans un pays (narratif et préparation).
int? recipeIdForPlant(List<Recipe> recipes, int plantId, int? countryId) {
  for (final recipe in recipes) {
    if (recipe.plantId == plantId &&
        (countryId == null || recipe.condition?.countryId == countryId)) {
      return recipe.id;
    }
  }
  return null;
}

/// Toutes les maladies d'un pays, urgences comprises (parcours Maladie de la
/// maquette : les urgences n'ont plus d'entrée séparée sur l'accueil).
final countryConditionsProvider = StateNotifierProvider.autoDispose
    .family<
      CatalogueListController<Condition>,
      AsyncValue<List<Condition>>,
      int
    >((ref, countryId) {
      final repository = ref.watch(catalogueRepositoryProvider);
      return CatalogueListController(() => repository.allConditions(countryId));
    });

typedef ConditionQuery = ({int countryId, bool emergency});
final conditionsProvider = StateNotifierProvider.autoDispose
    .family<
      CatalogueListController<Condition>,
      AsyncValue<List<Condition>>,
      ConditionQuery
    >((ref, query) {
      final repository = ref.watch(catalogueRepositoryProvider);
      return CatalogueListController(
        () =>
            repository.conditions(query.countryId, emergency: query.emergency),
      );
    });
final vitaminsProvider = StateNotifierProvider.autoDispose
    .family<CatalogueListController<Vitamin>, AsyncValue<List<Vitamin>>, int>((
      ref,
      countryId,
    ) {
      final repository = ref.watch(catalogueRepositoryProvider);
      return CatalogueListController(() => repository.vitamins(countryId));
    });

// Un fetch de détail propre, jamais une fiche construite depuis une liste incomplète.
final conditionProvider = FutureProvider.autoDispose.family<Condition, int>((
  ref,
  id,
) {
  ref.keepAlive();
  return ref.watch(catalogueRepositoryProvider).condition(id);
});
final vitaminProvider = FutureProvider.autoDispose.family<Vitamin, int>((
  ref,
  id,
) {
  ref.keepAlive();
  return ref.watch(catalogueRepositoryProvider).vitamin(id);
});
final plantProvider = FutureProvider.autoDispose.family<Plant, int>((ref, id) {
  ref.keepAlive();
  return ref.watch(catalogueRepositoryProvider).plant(id);
});
final recipeProvider = FutureProvider.autoDispose.family<Recipe, int>((
  ref,
  id,
) {
  ref.keepAlive();
  return ref.watch(catalogueRepositoryProvider).recipe(id);
});
typedef MethodQuery = ({int conditionId, int methodId});
final methodProvider = FutureProvider.autoDispose
    .family<MethodLink, MethodQuery>((ref, query) {
      ref.keepAlive();
      return ref
          .watch(catalogueRepositoryProvider)
          .method(query.conditionId, query.methodId);
    });

class VoiceCatalogueSnapshot {
  const VoiceCatalogueSnapshot({
    required this.conditions,
    required this.vitamins,
    required this.plants,
  });

  final List<Condition> conditions;
  final List<Vitamin> vitamins;
  final List<Plant> plants;
}

final voiceCatalogueProvider = FutureProvider.autoDispose
    .family<VoiceCatalogueSnapshot, int?>((ref, countryId) async {
      ref.keepAlive();
      final repository = ref.watch(catalogueRepositoryProvider);
      if (countryId == null || countryId <= 0) {
        return VoiceCatalogueSnapshot(
          conditions: const [],
          vitamins: const [],
          plants: await repository.plants(),
        );
      }
      final results = await Future.wait([
        repository.allConditions(countryId),
        repository.vitamins(countryId),
        repository.plants(),
      ]);
      return VoiceCatalogueSnapshot(
        conditions: results[0] as List<Condition>,
        vitamins: results[1] as List<Vitamin>,
        plants: results[2] as List<Plant>,
      );
    });
