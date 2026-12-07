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
  testWidgets(
    'Premier lancement : splash -> langue -> audio -> sécurité parlée -> accueil',
    (tester) async {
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

      expect(find.text(AppInfo.tagline), findsOneWidget);

      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();

      // Étape 1 : choix de la langue (avec évocation vocale).
      expect(find.text('Français'), findsOneWidget);
      expect(find.text('Fɔngbè (Fon)'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(
        audioBackend.spoken.any((s) => s.$1 == 'Français' && s.$2 == 'fr-FR'),
        isTrue,
      );

      await tester.tap(find.text('Français'));
      await tester.pumpAndSettle();

      // Étape 2 : activation du haut-parleur demandée juste après la langue.
      expect(find.text(AppStrings.fr.speakerPromptTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.fr.speakerYes));
      await tester.pumpAndSettle();

      // Étape 3 : onboarding ultracourt avec phrase de sécurité lue à l'oral.
      expect(find.text(AppStrings.fr.safetyTitle), findsOneWidget);
      expect(find.text(AppStrings.fr.safetyPhrase), findsOneWidget);
      expect(
        audioBackend.spoken.any((s) => s.$1 == AppStrings.fr.safetyPhrase),
        isTrue,
      );

      await tester.tap(find.text(AppStrings.fr.startAction));
      await tester.pumpAndSettle();

      // Arrivée sur l'accueil avec le toggle haut-parleur en haut.
      expect(find.text('Maladie'), findsOneWidget);
      expect(find.text('Urgences'), findsOneWidget);
      expect(find.text('Vitamines'), findsOneWidget);
      expect(find.byIcon(Icons.volume_up_rounded), findsWidgets);

      // Couper l'audio depuis le header arrête la lecture et bascule l'icône.
      await tester.tap(find.byTooltip(AppStrings.fr.speakerOnTooltip));
      await tester.pumpAndSettle();
      expect(find.byTooltip(AppStrings.fr.speakerOffTooltip), findsOneWidget);
      expect(audioBackend.stopCount, greaterThan(0));
    },
  );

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
    expect(find.text(AppStrings.en.emergenciesTitle), findsOneWidget);
    expect(find.text(AppStrings.en.vitaminsTitle), findsOneWidget);
    expect(audioBackend.spoken, isEmpty);
  });
}
