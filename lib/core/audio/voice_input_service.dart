import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Abstraction pour tester l'entrée vocale sans microphone physique.
abstract class VoiceInputBackend {
  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
  });

  Future<void> startListening({
    required String localeId,
    required void Function(String words, bool isFinal) onResult,
  });

  Future<void> stopListening();
  Future<void> cancelListening();
}

class PlatformVoiceInputBackend implements VoiceInputBackend {
  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  void Function(String status)? _onStatus;
  void Function(String errorMessage)? _onError;

  @override
  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String errorMessage)? onError,
  }) async {
    _onStatus = onStatus;
    _onError = onError;
    if (_initialized) return true;
    try {
      _initialized = await _speech.initialize(
        onStatus: (status) => _onStatus?.call(status),
        onError: (SpeechRecognitionError error) =>
            _onError?.call(error.errorMsg),
      );
      return _initialized;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> startListening({
    required String localeId,
    required void Function(String words, bool isFinal) onResult,
  }) async {
    try {
      await _speech.listen(
        onResult: (SpeechRecognitionResult result) {
          onResult(result.recognizedWords, result.finalResult);
        },
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          localeId: localeId,
        ),
      );
    } catch (_) {
      _onError?.call('listen_failed');
    }
  }

  @override
  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {}
  }

  @override
  Future<void> cancelListening() async {
    try {
      await _speech.cancel();
    } catch (_) {}
  }
}

class VoiceInputService {
  VoiceInputService(this._backend);

  /// Erreurs où le micro marche mais la phrase n'a pas été comprise
  /// (silence, bruit, reconnaisseur occupé) : il suffit de réessayer.
  /// Les autres (permission refusée, pas de micro, pas de service de
  /// reconnaissance, réseau) rendent la dictée indisponible.
  static bool isRetryableError(String errorMessage) => const {
    'error_no_match',
    'error_speech_timeout',
    'error_busy',
    'error_recognizer_busy',
  }.contains(errorMessage);

  final VoiceInputBackend _backend;

  Future<bool> start({
    required String localeId,
    required void Function(String words, bool isFinal) onResult,
    VoidCallback? onListeningDone,
    void Function(String errorMessage)? onError,
  }) async {
    final ready = await _backend.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          onListeningDone?.call();
        }
      },
      onError: onError,
    );
    if (!ready) return false;

    await _backend.startListening(localeId: localeId, onResult: onResult);
    return true;
  }

  Future<void> stop() => _backend.stopListening();
  Future<void> cancel() => _backend.cancelListening();
}

final voiceInputProvider = Provider<VoiceInputService>((ref) {
  final service = VoiceInputService(PlatformVoiceInputBackend());
  ref.onDispose(service.cancel);
  return service;
});
