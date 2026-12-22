import 'package:afro_mansin/app/router/app_router.dart';
import 'package:afro_mansin/core/api/public_api.dart';
import 'package:afro_mansin/core/audio/audio_guide_service.dart';
import 'package:afro_mansin/core/audio/voice_input_service.dart';
import 'package:afro_mansin/core/i18n/app_strings.dart';
import 'package:afro_mansin/features/catalogue/domain/catalogue.dart';
import 'package:afro_mansin/features/catalogue/domain/concern_matcher.dart';
import 'package:afro_mansin/features/catalogue/presentation/catalogue_strings.dart';
import 'package:afro_mansin/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalogue_test_support.dart';

class _FakeVoiceBackend implements VoiceInputBackend {
  _FakeVoiceBackend({
    this.available = true,
    this.scriptedText = '',
    this.errorToEmit,
  });

  final bool available;
  final String scriptedText;
  final String? errorToEmit;
  void Function(String errorMessage)? _onError;
  bool cancelled = false;
  bool stopped = false;

  @override
  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
  }) async {
    _onError = onError;
    return available;
  }

  @override
  Future<void> startListening({
    required String localeId,
    required void Function(String words, bool isFinal) onResult,
  }) async {
    if (errorToEmit != null) {
      _onError?.call(errorToEmit!);
      return;
    }
    onResult(scriptedText, true);
  }

  @override
  Future<void> stopListening() async {
    stopped = true;
  }

  @override
  Future<void> cancelListening() async {
    cancelled = true;
  }
}

class _QuietAudioBackend implements AudioGuideBackend {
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
  group('ConcernMatcher', () {
    const conditions = [
      Condition(id: 1, name: 'Constipation', countryId: 1, isEmergency: false),
      Condition(
        id: 2,
        name: 'Brûlure thermique',
        countryId: 1,
        isEmergency: true,
      ),
    ];
    const vitamins = [Vitamin(id: 1, name: 'Vitamine C', countryId: 1)];
    const plants = [
      Plant(
        id: 1,
        name: 'Séné africain',
        scientificName: 'Cassia italica',
        localNames: [LocalName(language: 'Fon', name: 'Agwema\nAgouègbé')],
      ),
      Plant(
        id: 4,
        name: 'Orange(r) doux',
        scientificName: 'Citrus sinensis',
        localNames: [LocalName(language: 'Fon', name: 'yovozin')],
      ),
    ];

    test('oriente directement sur une maladie depuis un symptôme parlé', () {
      final result = ConcernMatcher.resolve(
        query: "j'ai mal au ventre, je suis constipé",
        conditions: conditions,
        vitamins: vitamins,
        plants: plants,
        countryId: 1,
      );

      expect(result.directTarget, isNotNull);
      expect(result.directTarget!.kind, ConcernKind.disease);
      expect(result.directTarget!.title, 'Constipation');
    });

    test('un symptôme vague propose la fiche sans l’ouvrir directement', () {
      final result = ConcernMatcher.resolve(
        query: "j'ai mal au ventre",
        conditions: conditions,
        vitamins: vitamins,
        plants: plants,
        countryId: 1,
      );

      expect(result.proposals.map((p) => p.title), contains('Constipation'));
      expect(result.directTarget, isNull);
    });

    test('les accents de ton saisis à part ne coupent pas le mot', () {
      expect(ConcernMatcher.normalize('kpo\u0301ndo'), 'kpondo');
      expect(ConcernMatcher.normalize('Ɖɔ\u0300kpɔ\u0301'), 'dokpo');
    });

    test('distingue « pas compris » de « micro indisponible »', () {
      expect(VoiceInputService.isRetryableError('error_no_match'), isTrue);
      expect(
        VoiceInputService.isRetryableError('error_speech_timeout'),
        isTrue,
      );
      expect(VoiceInputService.isRetryableError('error_permission'), isFalse);
      expect(VoiceInputService.isRetryableError('listen_failed'), isFalse);
    });

    test('oriente directement sur une urgence en cas de brûlure', () {
      final result = ConcernMatcher.resolve(
        query: "je me suis brûlé avec de l'eau chaude",
        conditions: conditions,
        vitamins: vitamins,
        plants: plants,
        countryId: 1,
      );

      expect(result.directTarget, isNotNull);
      expect(result.directTarget!.kind, ConcernKind.emergency);
      expect(result.directTarget!.title, 'Brûlure thermique');
    });

    test('reconnaît un nom local même sans accents spéciaux', () {
      final result = ConcernMatcher.resolve(
        query: 'agouegbe',
        conditions: conditions,
        vitamins: vitamins,
        plants: plants,
        countryId: 1,
      );

      expect(result.directTarget, isNotNull);
      expect(result.directTarget!.kind, ConcernKind.plant);
      expect(result.directTarget!.id, 1);
    });

    test('retourne plusieurs propositions si la demande est ambiguë', () {
      final result = ConcernMatcher.resolve(
        query: 'orange',
        conditions: conditions,
        vitamins: vitamins,
        plants: plants,
        countryId: 1,
      );

      expect(result.directTarget, isNull);
      expect(result.proposals, hasLength(2));
      expect(result.proposals.map((p) => p.title), contains('Orange(r) doux'));
      expect(result.proposals.map((p) => p.title), contains('Vitamine C'));
    });

    test('retourne une liste vide si rien ne correspond', () {
      final result = ConcernMatcher.resolve(
        query: 'xyzintrouvable',
        conditions: conditions,
        vitamins: vitamins,
        plants: plants,
        countryId: 1,
      );
      expect(result.proposals, isEmpty);
      expect(result.directTarget, isNull);
    });
  });

  group('VoiceConcernScreen', () {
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

    Future<void> startAtHome(
      WidgetTester tester,
      _FakeVoiceBackend voiceBackend,
    ) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = createAppRouter(initialLocation: AppRoutes.home);
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publicApiProvider.overrideWithValue(
              PublicApi(catalogueDio(adapter)),
            ),
            appRouterProvider.overrideWithValue(router),
            audioGuideProvider.overrideWithValue(
              AudioGuideService(_QuietAudioBackend()),
            ),
            voiceInputProvider.overrideWithValue(
              VoiceInputService(voiceBackend),
            ),
          ],
          child: const AmaApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'Bouton micro sur accueil -> dictée constipation -> ouvre la fiche maladie',
      (tester) async {
        final voice = _FakeVoiceBackend(scriptedText: 'constipation');
        await startAtHome(tester, voice);

        await tester.tap(find.byTooltip(AppStrings.fr.voiceSearchTooltip));
        await tester.pumpAndSettle();

        final strings = CatalogueStrings.of(AppLanguage.fr);
        expect(find.text(strings.voiceTitle), findsOneWidget);

        await tester.tap(find.byIcon(Icons.mic_rounded));
        await tester.pumpAndSettle();

        // Orientation directe sur la page Constipation.
        expect(find.text('Constipation'), findsOneWidget);
        expect(find.text('Séné africain'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Micro indisponible : affiche le message et permet la recherche saisie',
      (tester) async {
        final voice = _FakeVoiceBackend(available: false);
        await startAtHome(tester, voice);

        await tester.tap(find.byTooltip(AppStrings.fr.voiceSearchTooltip));
        await tester.pumpAndSettle();

        final strings = CatalogueStrings.of(AppLanguage.fr);
        await tester.tap(find.byIcon(Icons.mic_rounded));
        await tester.pumpAndSettle();
        expect(find.text(strings.voiceUnavailable), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'orange');
        await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
        await tester.pumpAndSettle();

        expect(find.text(strings.voiceProposalsTitle), findsOneWidget);
        expect(find.text('Orange(r) doux'), findsOneWidget);
        expect(find.text('Vitamine C'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Phrase non comprise : invite à réessayer sans dire que le micro est indisponible',
      (tester) async {
        final voice = _FakeVoiceBackend(errorToEmit: 'error_no_match');
        await startAtHome(tester, voice);

        await tester.tap(find.byTooltip(AppStrings.fr.voiceSearchTooltip));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.mic_rounded));
        await tester.pumpAndSettle();

        final strings = CatalogueStrings.of(AppLanguage.fr);
        expect(find.text(strings.voiceNotUnderstood), findsOneWidget);
        expect(find.text(strings.voiceUnavailable), findsNothing);
        expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Aucune correspondance propose les entrées de l’accueil', (
      tester,
    ) async {
      final voice = _FakeVoiceBackend(scriptedText: 'rien du tout');
      await startAtHome(tester, voice);

      await tester.tap(find.byTooltip(AppStrings.fr.voiceSearchTooltip));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.mic_rounded));
      await tester.pumpAndSettle();

      final strings = CatalogueStrings.of(AppLanguage.fr);
      expect(find.text(strings.noSearchResults), findsOneWidget);
      expect(find.text('Maladies'), findsOneWidget);
      expect(find.text(strings.countryPlantsTitle), findsOneWidget);
      expect(find.text(strings.countryScreenTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
