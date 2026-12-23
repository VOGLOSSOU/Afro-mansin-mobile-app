import 'package:afro_mansin/app/router/app_router.dart';
import 'package:afro_mansin/core/api/public_api.dart';
import 'package:afro_mansin/core/audio/audio_guide_service.dart';
import 'package:afro_mansin/features/catalogue/presentation/catalogue_routes.dart';
import 'package:afro_mansin/features/catalogue/presentation/screens/catalogue_screens.dart';
import 'package:afro_mansin/features/catalogue/presentation/screens/country_screens.dart';
import 'package:afro_mansin/features/catalogue/presentation/screens/plant_screen.dart';
import 'package:afro_mansin/features/home/presentation/screens/home_screen.dart';
import 'package:afro_mansin/main.dart';
import 'dart:io';

import 'package:afro_mansin/features/catalogue/presentation/widgets/catalogue_widgets.dart';
import 'package:afro_mansin/features/catalogue/presentation/widgets/country_flags.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalogue_test_support.dart';

/// Parcours de la maquette « retours client » (design/prototype) :
/// accueil Maladie / Plantes / Pays, écran Pays, recherche, 🏠, fiche plante.
class _QuietAudio implements AudioGuideBackend {
  @override
  Future<bool> hasAsset(String assetPath) async => false;
  @override
  Future<void> playAsset(String assetPath) async {}
  @override
  Future<void> speakTts(String text, {required String locale}) async {}
  @override
  Future<void> stopAll() async {}
  @override
  Future<void> dispose() async {}
}

void main() {
  late CatalogueAdapter adapter;
  setUp(() {
    adapter = CatalogueAdapter();
    SharedPreferences.setMockInitialValues({
      'app_language_code': 'fr',
      'app_audio_enabled': false,
      'app_audio_configured': true,
      'onboarding_seen': true,
    });
  });

  Future<void> start(
    WidgetTester tester, {
    String location = AppRoutes.home,
    Size size = const Size(430, 932),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = createAppRouter(initialLocation: location);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicApiProvider.overrideWithValue(PublicApi(catalogueDio(adapter))),
          appRouterProvider.overrideWithValue(router),
          audioGuideProvider.overrideWithValue(
            AudioGuideService(_QuietAudio()),
          ),
        ],
        child: const AmaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(
        finder,
        300,
        scrollable: find.byType(Scrollable).last,
      );

  test('Le 🏠 du catalogue vise bien la route de l’accueil', () {
    expect(CatalogueRoutes.home, AppRoutes.home);
  });

  testWidgets(
    'Accueil → Plantes : toutes les plantes du pays, fiche avec recette',
    (tester) async {
      await start(tester);
      await tapText(tester, 'Plantes');

      expect(find.byType(CountryPlantsScreen), findsOneWidget);
      expect(find.text('Toutes les plantes'), findsWidgets);
      for (final name in ['Séné africain', 'Papayier', 'Orange(r) doux']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(
        adapter.requests.where((r) => r.path == '/indications'),
        hasLength(1),
      );

      await tapText(tester, 'Séné africain');
      expect(find.byType(PlantScreen), findsOneWidget);
      // La fiche s'ouvre avec la recette du pays (narratif, préparation…).
      expect(adapter.requests.any((r) => r.path == '/indications/1'), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Accueil → Pays : liste de la maquette, retour à l’accueil', (
    tester,
  ) async {
    await start(tester);
    await tapText(tester, 'Changer de pays');

    expect(find.byType(CountryPickerScreen), findsOneWidget);
    expect(find.text('Bénin'), findsOneWidget);
    expect(find.text('3 plantes 🌿'), findsOneWidget);
    expect(find.text('Algérie'), findsOneWidget);

    await tapText(tester, 'Bénin');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Recherche : trouve une maladie et une plante par nom local', (
    tester,
  ) async {
    await start(tester, location: CatalogueRoutes.search);

    await tester.enterText(find.byType(TextField), 'constip');
    await tester.pumpAndSettle();
    expect(find.text('Maladies'), findsOneWidget);
    expect(find.text('Constipation'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'agwema');
    await tester.pumpAndSettle();
    expect(find.text('Plantes'), findsOneWidget);
    expect(find.text('Séné africain'), findsOneWidget);
    await tapText(tester, 'Séné africain');
    // Ouverte depuis la recherche, la fiche a quand même sa recette du pays.
    expect(adapter.requests.any((r) => r.path == '/indications/1'), isTrue);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'constip');
    await tester.pumpAndSettle();
    await tapText(tester, 'Constipation');
    expect(find.byType(ConditionScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Barre de recherche et 🏠 présents sur les écrans du catalogue', (
    tester,
  ) async {
    await start(tester);
    await tapText(tester, 'Maladie');

    expect(find.byKey(const ValueKey('search-shortcut')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('search-shortcut')));
    await tester.pumpAndSettle();
    expect(find.byType(PlantSearchScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapText(tester, 'Constipation');
    await tapText(tester, 'Séné africain');
    await tester.tap(find.byTooltip('Accueil'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Fiche plante : narratif avant les photos, puis autres plantes de la maladie',
    (tester) async {
      final recipe = Map<String, dynamic>.from(
        adapter.responses['/indications/1'] as Map,
      )..['narratif_francais'] = 'Le séné aide en cas de constipation.';
      adapter.responses['/indications/1'] = recipe;

      // Écran très haut : toute la fiche est construite, l'ordre se compare.
      await start(
        tester,
        location: CatalogueRoutes.plant(1, recipeId: 1, countryId: 1),
        size: const Size(430, 6000),
      );

      double y(String text) => tester.getTopLeft(find.text(text).first).dy;
      // Ordre de la maquette : noms locaux, attention, narratif, photos,
      // description, recette.
      expect(y('Noms dans les langues'), lessThan(y('Attention')));
      expect(
        y('Attention'),
        lessThan(y('Le séné aide en cas de constipation.')),
      );
      expect(
        y('Le séné aide en cas de constipation.'),
        lessThan(y('Aucune photo disponible')),
      );
      expect(y('Aucune photo disponible'), lessThan(y('Description')));
      expect(y('Description'), lessThan(y('Posologie')));

      await scrollTo(
        tester,
        find.text('Autres plantes contre la même maladie'),
      );
      await scrollTo(tester, find.text('Papayier'));
      expect(find.text('Papayier'), findsOneWidget);
      await tapText(tester, 'Papayier');
      expect(adapter.requests.any((r) => r.path == '/plantes/3'), isTrue);
      expect(adapter.requests.any((r) => r.path == '/indications/3'), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Liste Maladie : une seule barre de recherche, drapeau du pays en fond',
    (tester) async {
      await start(tester, location: '/catalogue/maladies');
      // Plus de champ de filtre dans la liste : seule la barre du haut reste.
      expect(find.byType(TextField), findsNothing);
      expect(find.byKey(const ValueKey('search-shortcut')), findsOneWidget);
      final heading = tester.widget<CatalogueHeading>(
        find.byType(CatalogueHeading),
      );
      expect(heading.flagAsset, 'assets/flags/bj.png');
      expect(tester.takeException(), isNull);
    },
  );

  test('Chaque pays de la maquette retrouve son drapeau embarqué', () {
    for (final name in maquetteCountries) {
      final asset = flagAssetFor(name);
      expect(asset, isNotNull, reason: name);
      expect(File(asset!).existsSync(), isTrue, reason: asset);
    }
    expect(flagAssetFor('Côte d’Ivoire'), 'assets/flags/ci.png');
    expect(flagAssetFor('  BÉNIN '), 'assets/flags/bj.png');
    expect(flagAssetFor('Pays inconnu'), isNull);
  });

  testWidgets(
    'Copier « L’essentiel à écouter » : texte entier dans le presse-papiers',
    (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      const long =
          'Le séné africain est un petit arbuste des régions sèches. Ses feuilles '
          'soulagent la constipation passagère chez l’adulte en bonne santé.';
      final recipe = Map<String, dynamic>.from(
        adapter.responses['/indications/1'] as Map,
      )..['narratif_francais'] = long;
      adapter.responses['/indications/1'] = recipe;
      await start(
        tester,
        location: CatalogueRoutes.plant(1, recipeId: 1, countryId: 1),
        size: const Size(430, 4000),
      );

      // Seul le long texte a une icône de copie, pas les petites sections.
      expect(find.byTooltip('Copier : Posologie'), findsNothing);
      expect(find.byTooltip('Copier : Description'), findsNothing);

      // Le narratif replié est copié en entier.
      await tester.tap(find.byTooltip('Copier : L’essentiel à écouter'));
      await tester.pumpAndSettle();
      expect(copied.last, 'L’essentiel à écouter\n$long');
      expect(find.text('Copié dans le presse-papiers'), findsOneWidget);
    },
  );
}
