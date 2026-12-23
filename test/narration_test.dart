import 'package:afro_mansin/app/router/app_router.dart';
import 'package:afro_mansin/core/api/public_api.dart';
import 'package:afro_mansin/core/audio/audio_guide_service.dart';
import 'package:afro_mansin/features/catalogue/presentation/catalogue_routes.dart';
import 'package:afro_mansin/features/catalogue/presentation/screens/plant_screen.dart';
import 'package:afro_mansin/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalogue_test_support.dart';

/// Lecture à voix haute : chaque écran parle dès son ouverture, sans attendre
/// le réseau ni que le texte soit visible à l'écran.
class _SpyAudioBackend implements AudioGuideBackend, AudioWarmUp {
  final List<(String text, String locale)> spoken = [];
  final List<String> warmedUp = [];
  int stopCount = 0;

  @override
  Future<bool> hasAsset(String assetPath) async => false;
  @override
  Future<void> playAsset(String assetPath) async {}
  @override
  Future<void> speakTts(String text, {required String locale}) async {
    spoken.add((text, locale));
  }

  @override
  Future<void> stopAll() async => stopCount++;
  @override
  Future<void> dispose() async {}
  @override
  Future<void> warmUp(String locale) async => warmedUp.add(locale);
}

void main() {
  late CatalogueAdapter adapter;
  late _SpyAudioBackend audio;

  setUp(() {
    adapter = CatalogueAdapter();
    audio = _SpyAudioBackend();
    SharedPreferences.setMockInitialValues({
      'app_language_code': 'fr',
      'app_audio_enabled': true,
      'app_audio_configured': true,
      'onboarding_seen': true,
    });
  });

  Future<void> start(
    WidgetTester tester,
    String location, {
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
          audioGuideProvider.overrideWithValue(AudioGuideService(audio)),
        ],
        child: const AmaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('La voix est préparée pendant le splash, avant le premier écran', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicApiProvider.overrideWithValue(PublicApi(catalogueDio(adapter))),
          audioGuideProvider.overrideWithValue(AudioGuideService(audio)),
        ],
        child: const AmaApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    // Préparée dès le début du splash (qui dure 6 s), dans la langue de l'utilisateur.
    expect(audio.warmedUp, ['fr-FR']);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
  });

  testWidgets('Une liste lit sa consigne tout de suite, même sans réseau', (
    tester,
  ) async {
    adapter.offline = true;
    await start(tester, '/catalogue/maladies');
    expect(find.text('Pas de connexion internet'), findsOneWidget);
    // La consigne est lue sans attendre les données (ici : jamais arrivées).
    expect(
      audio.spoken,
      contains(('Choisissez une maladie ou un symptôme.', 'fr-FR')),
    );
  });

  testWidgets(
    'Fiche plante : le narratif est lu à l’ouverture, même hors de l’écran',
    (tester) async {
      final recipe = Map<String, dynamic>.from(
        adapter.responses['/indications/1'] as Map,
      )..['narratif_francais'] = 'Le séné africain soulage la constipation.';
      adapter.responses['/indications/1'] = recipe;

      // Petit écran : le narratif est sous les noms locaux et les précautions.
      await start(
        tester,
        CatalogueRoutes.plant(1, recipeId: 1, countryId: 1),
        size: const Size(320, 560),
      );
      expect(audio.spoken.last, (
        'Le séné africain soulage la constipation.',
        'fr-FR',
      ));
    },
  );

  testWidgets(
    'Fiche plante sans narratif : le nom et la description sont lus',
    (tester) async {
      await start(tester, CatalogueRoutes.plant(1, recipeId: 1, countryId: 1));
      expect(audio.spoken.last.$1, startsWith('Séné africain. '));
    },
  );

  testWidgets('Écran maladie : son nom et ses plantes sont lus à l’ouverture', (
    tester,
  ) async {
    await start(tester, CatalogueRoutes.condition(1, 1));
    expect(
      audio.spoken.last.$1,
      'Constipation. Plantes proposées : Séné africain, Papayier, Orange(r) doux.',
    );
  });

  testWidgets('Ouvrir un écran coupe la lecture du précédent', (tester) async {
    await start(tester, '/catalogue/maladies');
    final stopsBefore = audio.stopCount;
    await tester.tap(find.text('Constipation').last);
    await tester.pumpAndSettle();
    expect(audio.stopCount, greaterThan(stopsBefore));
    expect(audio.spoken.last.$1, startsWith('Constipation.'));
  });

  testWidgets('Audio coupé : aucune lecture automatique', (tester) async {
    SharedPreferences.setMockInitialValues({
      'app_language_code': 'fr',
      'app_audio_enabled': false,
      'app_audio_configured': true,
      'onboarding_seen': true,
    });
    await start(tester, CatalogueRoutes.condition(1, 1));
    expect(audio.spoken, isEmpty);
  });

  testWidgets(
    'Narratif long : début affiché, « Lire la suite », mais la voix lit tout',
    (tester) async {
      const long =
          'Ail (Allium sativum) est une plante traditionnellement utilisée au '
          'Bénin en cas d’hypertension. C’est une plante vivace bulbeuse, avec '
          'des fleurs rosé pâle et un bulbe composé de gousses.';
      final recipe = Map<String, dynamic>.from(
        adapter.responses['/indications/1'] as Map,
      )..['narratif_francais'] = long;
      adapter.responses['/indications/1'] = recipe;
      await start(
        tester,
        CatalogueRoutes.plant(1, recipeId: 1, countryId: 1),
        size: const Size(430, 3000),
      );

      // La voix lit le texte entier, pas l'extrait.
      expect(audio.spoken.last.$1, long);
      // À l'écran : l'extrait et le bouton.
      expect(find.text(long), findsNothing);
      expect(find.text(previewOf(long)!), findsOneWidget);
      await tester.tap(find.text('Lire la suite'));
      await tester.pumpAndSettle();
      expect(find.text(long), findsOneWidget);
      await tester.tap(find.text('Réduire'));
      await tester.pumpAndSettle();
      expect(find.text(previewOf(long)!), findsOneWidget);
    },
  );

  test('L’extrait coupe à la fin d’un mot ; un texte court reste entier', () {
    const text =
        'Le séné africain est un petit arbuste des régions sèches dont les feuilles '
        'soulagent la constipation passagère chez l’adulte en bonne santé.';
    final preview = previewOf(text)!;
    expect(preview.length, lessThanOrEqualTo(101));
    expect(preview, endsWith('…'));
    expect(text.startsWith(preview.substring(0, preview.length - 1)), isTrue);
    expect(previewOf('Texte court.'), isNull);
  });
}
