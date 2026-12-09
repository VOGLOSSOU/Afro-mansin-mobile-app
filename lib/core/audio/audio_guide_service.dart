import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import '../i18n/app_strings.dart';

/// Abstraction pour tester la logique audio sans dépendre des plugins natifs.
abstract class AudioGuideBackend {
  Future<bool> hasAsset(String assetPath);
  Future<void> playAsset(String assetPath);
  Future<void> speakTts(String text, {required String locale});
  Future<void> stopAll();
  Future<void> dispose();
}

class PlatformAudioGuideBackend implements AudioGuideBackend {
  AudioPlayer? _player;
  FlutterTts? _tts;
  Set<String>? _knownAssets;
  bool _ttsConfigured = false;

  Future<Set<String>> _loadAssets() async {
    if (_knownAssets != null) return _knownAssets!;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _knownAssets = manifest.listAssets().toSet();
    } catch (_) {
      _knownAssets = const {};
    }
    return _knownAssets!;
  }

  @override
  Future<bool> hasAsset(String assetPath) async {
    final assets = await _loadAssets();
    return assets.contains(assetPath);
  }

  @override
  Future<void> playAsset(String assetPath) async {
    try {
      _player ??= AudioPlayer();
      await _player!.stop();
      await _player!.setAsset(assetPath);
      await _player!.play();
    } catch (_) {
      // Ne jamais bloquer l'interface si le lecteur audio natif échoue.
    }
  }

  @override
  Future<void> speakTts(String text, {required String locale}) async {
    try {
      _tts ??= FlutterTts();
      if (!_ttsConfigured) {
        await _tts!.awaitSpeakCompletion(true);
        await _tts!.setSpeechRate(0.48);
        _ttsConfigured = true;
      }
      await _tts!.setLanguage(locale);
      await _tts!.speak(text);
    } catch (_) {
      // En tests VM ou si aucun moteur TTS n'est disponible : ignorer proprement.
    }
  }

  @override
  Future<void> stopAll() async {
    try {
      await _player?.stop();
    } catch (_) {}
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    try {
      await _player?.dispose();
    } catch (_) {}
    try {
      await _tts?.stop();
    } catch (_) {}
  }
}

/// Service audio centralisé :
/// 1) Priorité absolue aux fichiers enregistrés (`assets/audio/<lang>/<key>.mp3`).
/// 2) Repli sur la synthèse vocale (`flutter_tts`) uniquement pour FR et EN.
/// 3) Jamais de TTS FR/EN sur du Fongbe (prononciation incompréhensible).
class AudioGuideService {
  AudioGuideService(this._backend);

  final AudioGuideBackend _backend;
  int _generation = 0;

  static String assetPath(AppLanguage language, String key) =>
      'assets/audio/${language.code}/$key.mp3';

  /// Joue un prompt d'interface identifié par [assetKey].
  /// Retourne `true` si la lecture est allée au bout sans être interrompue.
  Future<bool> playPrompt({
    required AppLanguage language,
    required String assetKey,
    String? fallbackText,
    bool enabled = true,
  }) async {
    if (!enabled) return false;
    final generation = ++_generation;

    final path = assetPath(language, assetKey);
    final hasFile = await _backend.hasAsset(path);
    if (generation != _generation) return false;

    if (hasFile) {
      await _backend.playAsset(path);
      return generation == _generation;
    }

    if (language.supportsTtsFallback &&
        fallbackText != null &&
        fallbackText.trim().isNotEmpty) {
      await _backend.speakTts(fallbackText.trim(), locale: language.ttsLocale!);
      return generation == _generation;
    }

    return false;
  }

  /// Lit un texte libre (contenu du catalogue, intro d'une liste) avec la voix
  /// du téléphone. Le contenu de l'API est en français : l'appelant choisit [locale].
  Future<bool> speakText(
    String text, {
    required String locale,
    bool enabled = true,
  }) async {
    final trimmed = text.trim();
    if (!enabled || trimmed.isEmpty) return false;
    final generation = ++_generation;
    await _backend.stopAll();
    if (generation != _generation) return false;
    await _backend.speakTts(trimmed, locale: locale);
    return generation == _generation;
  }

  /// Numéro de la dernière lecture lancée, pour [stopIfCurrent].
  int get generation => _generation;

  /// Coupe la lecture seulement si aucune autre n'a été lancée depuis [generation]
  /// (un écran qui se ferme ne coupe pas la narration de l'écran suivant).
  Future<void> stopIfCurrent(int generation) async {
    if (generation == _generation) await stop();
  }

  /// Coupe immédiatement toute narration en cours et invalide les séquences actives.
  Future<void> stop() async {
    _generation++;
    await _backend.stopAll();
  }

  Future<void> dispose() => _backend.dispose();
}

final audioGuideProvider = Provider<AudioGuideService>((ref) {
  final service = AudioGuideService(PlatformAudioGuideBackend());
  ref.onDispose(service.dispose);
  return service;
});
