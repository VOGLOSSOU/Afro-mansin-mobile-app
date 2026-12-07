import 'package:afro_mansin/core/audio/audio_guide_service.dart';
import 'package:afro_mansin/core/i18n/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAudioBackend implements AudioGuideBackend {
  _RecordingAudioBackend({this.availableAssets = const {}});

  final Set<String> availableAssets;
  final List<String> playedAssets = [];
  final List<(String text, String locale)> spokenTts = [];
  int stopCount = 0;

  @override
  Future<bool> hasAsset(String assetPath) async =>
      availableAssets.contains(assetPath);

  @override
  Future<void> playAsset(String assetPath) async {
    playedAssets.add(assetPath);
  }

  @override
  Future<void> speakTts(String text, {required String locale}) async {
    spokenTts.add((text, locale));
  }

  @override
  Future<void> stopAll() async {
    stopCount++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  test('Lit en priorité le fichier MP3 local s’il existe', () async {
    final backend = _RecordingAudioBackend(
      availableAssets: {'assets/audio/fon/safety_phrase.mp3'},
    );
    final service = AudioGuideService(backend);

    final played = await service.playPrompt(
      language: AppLanguage.fon,
      assetKey: AudioAssetKeys.safetyPhrase,
      fallbackText: 'Texte ignoré',
    );

    expect(played, isTrue);
    expect(backend.playedAssets, ['assets/audio/fon/safety_phrase.mp3']);
    expect(backend.spokenTts, isEmpty);
  });

  test('Bascule sur le TTS natif uniquement pour FR et EN', () async {
    final backend = _RecordingAudioBackend();
    final service = AudioGuideService(backend);

    final playedFr = await service.playPrompt(
      language: AppLanguage.fr,
      assetKey: AudioAssetKeys.safetyPhrase,
      fallbackText: 'Phrase de sécurité',
    );
    final playedEn = await service.playPrompt(
      language: AppLanguage.en,
      assetKey: AudioAssetKeys.safetyPhrase,
      fallbackText: 'Safety phrase',
    );

    expect(playedFr, isTrue);
    expect(playedEn, isTrue);
    expect(backend.spokenTts, [
      ('Phrase de sécurité', 'fr-FR'),
      ('Safety phrase', 'en-US'),
    ]);
  });

  test('N’utilise jamais le TTS FR/EN pour du Fongbe sans MP3', () async {
    final backend = _RecordingAudioBackend();
    final service = AudioGuideService(backend);

    final played = await service.playPrompt(
      language: AppLanguage.fon,
      assetKey: AudioAssetKeys.safetyPhrase,
      fallbackText: 'Nùɖɔɖò',
    );

    expect(played, isFalse);
    expect(backend.playedAssets, isEmpty);
    expect(backend.spokenTts, isEmpty);
  });

  test('Reste muet quand enabled est false et coupe sur stop()', () async {
    final backend = _RecordingAudioBackend();
    final service = AudioGuideService(backend);

    final played = await service.playPrompt(
      language: AppLanguage.fr,
      assetKey: AudioAssetKeys.homeIntro,
      fallbackText: 'Accueil',
      enabled: false,
    );
    expect(played, isFalse);
    expect(backend.spokenTts, isEmpty);

    await service.stop();
    expect(backend.stopCount, 1);
  });
}
