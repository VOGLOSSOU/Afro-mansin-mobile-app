import 'package:afro_mansin/core/api/public_api.dart';
import 'package:afro_mansin/core/audio/audio_guide_service.dart';
import 'package:afro_mansin/core/i18n/app_strings.dart';
import 'package:afro_mansin/core/utils/app_info.dart';
import 'package:afro_mansin/features/preferences/data/app_preferences.dart';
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
  Future<void> stopAll() async {
    stopCount++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  // Taille d'un téléphone courant (les écrans défilent sur plus petit).
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets(
    'Premier lancement : splash 6 s -> langue + guidage vocal -> onboarding 4 pages -> accueil',
    (tester) async {
      phone(tester);
      SharedPreferences.setMockInitialValues({});
      final audioBackend = _SpyAudioBackend();
      final adapter = CatalogueAdapter();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioGuideProvider.overrideWithValue(
              AudioGuideService(audioBackend),
            ),
            publicApiProvider.overrideWithValue(
              PublicApi(catalogueDio(adapter)),
            ),
          ],
          child: const AmaApp(),
        ),
      );

      // Splash : toujours affiché à 5 s, terminé après 6 s.
      expect(find.text(AppInfo.tagline), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text(AppInfo.tagline), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Écran 1 : langue ET guidage vocal sur le même écran.
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Fɔngbè (Fon)'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text(AppStrings.fr.voiceGuideTitle), findsOneWidget);
      expect(
        audioBackend.spoken.any((s) => s.$1 == 'Français' && s.$2 == 'fr-FR'),
        isTrue,
      );
      // « Continuer » reste inactif tant qu'aucune langue n'est choisie.
      final continueButton = find.widgetWithText(
        FilledButton,
        AppStrings.fr.continueAction,
      );
      expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);

      await tester.tap(find.text('Français'));
      await tester.pumpAndSettle();
      // La question du guidage vocal est posée dans la langue choisie.
      expect(
        audioBackend.spoken.any(
          (s) => s.$1 == AppStrings.fr.speakerPromptVoice,
        ),
        isTrue,
      );
      await tester.ensureVisible(continueButton);
      await tester.pumpAndSettle();
      await tester.tap(continueButton);
      await tester.pumpAndSettle();

      // Onboarding : le parcours réel de l'app, page par page.
      expect(find.text(AppStrings.fr.onboardWelcomeTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.fr.nextAction));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.fr.onboardJourneyTitle), findsOneWidget);
      expect(find.text(AppStrings.fr.plantsTitle), findsOneWidget);
      expect(find.text(AppStrings.fr.countryTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.fr.nextAction));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.fr.onboardListenTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.fr.nextAction));
      await tester.pumpAndSettle();

      // Dernière page : sécurité, lue à voix haute.
      expect(find.text(AppStrings.fr.safetyTitle), findsOneWidget);
      expect(find.text(AppStrings.fr.safetyPhrase), findsOneWidget);
      expect(
        audioBackend.spoken.any((s) => s.$1 == AppStrings.fr.safetyPhrase),
        isTrue,
      );
      await tester.tap(find.text(AppStrings.fr.startAction));
      await tester.pumpAndSettle();

      // Accueil de la maquette : Maladie / Plantes / Pays.
      expect(find.text('Maladie'), findsOneWidget);
      expect(find.text(AppStrings.fr.plantsTitle), findsOneWidget);
      expect(find.text(AppStrings.fr.countrySubtitle), findsOneWidget);
      expect(find.text('Urgences'), findsNothing);
      expect(find.byIcon(Icons.volume_up_rounded), findsWidgets);

      // Couper l'audio depuis le header arrête la lecture et bascule l'icône.
      await tester.tap(find.byTooltip(AppStrings.fr.speakerOnTooltip));
      await tester.pumpAndSettle();
      expect(find.byTooltip(AppStrings.fr.speakerOffTooltip), findsOneWidget);
      expect(audioBackend.stopCount, greaterThan(0));

      // Préférences enregistrées : au prochain lancement, pas d'onboarding.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppPreferencesRepository.languageKey), 'fr');
      expect(
        prefs.getBool(AppPreferencesRepository.audioConfiguredKey),
        isTrue,
      );
      expect(prefs.getBool(AppPreferencesRepository.onboardingSeenKey), isTrue);
    },
  );

  testWidgets(
    'Guidage vocal coupé sur l’écran de langue : aucune lecture ensuite',
    (tester) async {
      phone(tester);
      SharedPreferences.setMockInitialValues({});
      final audioBackend = _SpyAudioBackend();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioGuideProvider.overrideWithValue(
              AudioGuideService(audioBackend),
            ),
            publicApiProvider.overrideWithValue(
              PublicApi(catalogueDio(CatalogueAdapter())),
            ),
          ],
          child: const AmaApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.fr.voiceGuideOff), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      audioBackend.spoken.clear();
      await tester.tap(find.text(AppStrings.en.continueAction));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.en.onboardWelcomeTitle), findsOneWidget);
      expect(audioBackend.spoken, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AppPreferencesRepository.audioEnabledKey), isFalse);
      expect(prefs.getString(AppPreferencesRepository.languageKey), 'en');
    },
  );

  testWidgets(
    'Petit écran et texte agrandi : splash, langue et onboarding sans débordement',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioGuideProvider.overrideWithValue(
              AudioGuideService(_SpyAudioBackend()),
            ),
            publicApiProvider.overrideWithValue(
              PublicApi(catalogueDio(CatalogueAdapter())),
            ),
          ],
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
            child: const AmaApp(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Français'));
      await tester.tap(find.text('Français'));
      await tester.pumpAndSettle();
      final next = find.text(AppStrings.fr.continueAction);
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      for (var page = 0; page < 3; page++) {
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(AppStrings.fr.nextAction));
        await tester.pumpAndSettle();
      }
      expect(find.text(AppStrings.fr.safetyTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Langue réglée mais onboarding pas vu : splash puis onboarding', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppPreferencesRepository.languageKey: 'fr',
      AppPreferencesRepository.audioEnabledKey: false,
      AppPreferencesRepository.audioConfiguredKey: true,
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioGuideProvider.overrideWithValue(
            AudioGuideService(_SpyAudioBackend()),
          ),
          publicApiProvider.overrideWithValue(
            PublicApi(catalogueDio(CatalogueAdapter())),
          ),
        ],
        child: const AmaApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.fr.onboardWelcomeTitle), findsOneWidget);
    // « Passer » mène directement à l'accueil.
    await tester.tap(find.text(AppStrings.fr.skipAction));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.fr.plantsTitle), findsOneWidget);
  });

  testWidgets('Déjà configuré en anglais : splash puis accueil en anglais', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      AppPreferencesRepository.languageKey: 'en',
      AppPreferencesRepository.audioEnabledKey: false,
      AppPreferencesRepository.audioConfiguredKey: true,
      AppPreferencesRepository.onboardingSeenKey: true,
    });
    final audioBackend = _SpyAudioBackend();
    final adapter = CatalogueAdapter();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioGuideProvider.overrideWithValue(AudioGuideService(audioBackend)),
          publicApiProvider.overrideWithValue(PublicApi(catalogueDio(adapter))),
        ],
        child: const AmaApp(),
      ),
    );

    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.en.diseaseTitle), findsOneWidget);
    expect(find.text(AppStrings.en.plantsTitle), findsOneWidget);
    expect(find.text(AppStrings.en.countrySubtitle), findsOneWidget);
    expect(audioBackend.spoken, isEmpty);
  });
}
