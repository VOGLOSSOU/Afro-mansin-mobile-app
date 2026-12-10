import 'package:afro_mansin/app/router/app_router.dart';
import 'package:afro_mansin/core/api/public_api.dart';
import 'package:afro_mansin/core/audio/audio_guide_service.dart';
import 'package:afro_mansin/core/i18n/app_strings.dart';
import 'package:afro_mansin/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalogue_test_support.dart';

class _SpyAudioBackend implements AudioGuideBackend {
  final List<(String text, String locale)> spoken = [];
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
}

void main() {
  late CatalogueAdapter adapter;
  late _SpyAudioBackend audio;

  setUp(() {
    adapter = CatalogueAdapter();
    audio = _SpyAudioBackend();
  });

  Future<void> start(
    WidgetTester tester, {
    required String language,
    bool audioEnabled = true,
  }) async {
    SharedPreferences.setMockInitialValues({
      'app_language_code': language,
      'app_audio_enabled': audioEnabled,
      'app_audio_configured': true,
      'onboarding_seen': true,
    });
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = createAppRouter(initialLocation: AppRoutes.home);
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

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Anglais : le catalogue suit la langue et signale le contenu FR',
    (tester) async {
      await start(tester, language: 'en');
      await tapText(tester, AppStrings.en.diseaseTitle);

      expect(find.text('Diseases'), findsOneWidget);
      expect(find.text('Choose a disease or a symptom.'), findsOneWidget);
      expect(find.text('Maladies'), findsNothing);
      // La consigne de la liste est lue avec la voix anglaise.
      expect(audio.spoken.last, ('Choose a disease or a symptom.', 'en-US'));

      await tapText(tester, 'Constipation');
      await tapText(tester, 'Séné africain');
      expect(find.text('Plant sheet'), findsOneWidget);
      expect(find.text(AppStrings.en.contentLanguageNotice!), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Dosage'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Posologie'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Fɔngbè : catalogue en français, avec la note de langue', (
    tester,
  ) async {
    await start(tester, language: 'fon');
    await tapText(tester, AppStrings.fon.diseaseTitle);
    expect(find.text('Choisissez une maladie ou un symptôme.'), findsOneWidget);

    await tapText(tester, 'Constipation');
    await tapText(tester, 'Séné africain');
    expect(find.text(AppStrings.fon.contentLanguageNotice!), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Audio coupé : pas de narration, mais les 🔊 lisent en français',
    (tester) async {
      await start(tester, language: 'fr', audioEnabled: false);
      await tapText(tester, AppStrings.fr.diseaseTitle);
      await tapText(tester, 'Constipation');
      expect(audio.spoken, isEmpty);

      await tester.tap(find.byTooltip('Écouter : Séné africain'));
      await tester.pump();
      expect(audio.spoken, [('Séné africain', 'fr-FR')]);

      await tapText(tester, 'Séné africain');
      await tester.scrollUntilVisible(
        find.byTooltip('Écouter : Posologie'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byTooltip('Écouter : Posologie'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Écouter : Posologie'));
      await tester.pump();
      expect(audio.spoken.last, (
        'Posologie. Boire un grand verre avant de se coucher',
        'fr-FR',
      ));
      expect(tester.takeException(), isNull);
    },
  );

  // Réponse enregistrée de production + champs narratif ajoutés au backend le 10/12/2026.
  void addNarrative({bool fon = false}) {
    final recipe = Map<String, dynamic>.from(
      adapter.responses['/indications/1'] as Map,
    );
    recipe['narratif_francais'] = 'Le séné africain soulage la constipation.';
    if (fon) {
      recipe['narratif_fon'] = 'Agwema nyí atín ɖé.';
      recipe['narratif_fon_audio_url'] = 'https://cdn.example.org/fon/1.mp3';
    }
    adapter.responses['/indications/1'] = recipe;
  }

  Future<void> openRecipe(WidgetTester tester, String disease) async {
    await tapText(tester, disease);
    await tapText(tester, 'Constipation');
    await tapText(tester, 'Séné africain');
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(
        finder,
        300,
        scrollable: find.byType(Scrollable).first,
      );

  testWidgets('Narratif FR : affiché et lu automatiquement', (tester) async {
    addNarrative();
    await start(tester, language: 'fr');
    await openRecipe(tester, AppStrings.fr.diseaseTitle);
    await scrollTo(tester, find.text('L’essentiel à écouter'));
    expect(
      find.text('Le séné africain soulage la constipation.'),
      findsOneWidget,
    );
    expect(
      audio.spoken,
      contains(('Le séné africain soulage la constipation.', 'fr-FR')),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Narratif fɔngbè : texte fon et enregistrement, jamais de TTS', (
    tester,
  ) async {
    addNarrative(fon: true);
    await start(tester, language: 'fon');
    await openRecipe(tester, AppStrings.fon.diseaseTitle);
    await scrollTo(tester, find.text('Agwema nyí atín ɖé.'));
    expect(
      find.text('Le séné africain soulage la constipation.'),
      findsNothing,
    );
    expect(find.byTooltip('Écouter en fɔngbè'), findsOneWidget);
    expect(audio.spoken.where((s) => s.$1.contains('Agwema')), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Narratif en anglais : texte français, pas de lecture auto', (
    tester,
  ) async {
    addNarrative();
    await start(tester, language: 'en');
    await openRecipe(tester, AppStrings.en.diseaseTitle);
    await scrollTo(tester, find.text('Key points to listen to'));
    expect(
      audio.spoken.where((s) => s.$1.contains('séné africain soulage')),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  test(
    'speakText respecte enabled ; stopIfCurrent ne coupe que sa lecture',
    () async {
      final backend = _SpyAudioBackend();
      final service = AudioGuideService(backend);

      expect(
        await service.speakText('Rien', locale: 'fr-FR', enabled: false),
        isFalse,
      );
      expect(backend.spoken, isEmpty);

      await service.speakText('Première', locale: 'fr-FR');
      final first = service.generation;
      await service.speakText('Seconde', locale: 'fr-FR');
      final stopsBefore = backend.stopCount;

      await service.stopIfCurrent(first);
      expect(backend.stopCount, stopsBefore);

      await service.stopIfCurrent(service.generation);
      expect(backend.stopCount, stopsBefore + 1);
    },
  );
}
