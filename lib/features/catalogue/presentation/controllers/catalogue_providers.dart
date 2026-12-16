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
