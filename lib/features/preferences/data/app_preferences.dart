import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/i18n/app_strings.dart';

/// État global mémorisé pour la langue de l'app et l'activation du haut-parleur.
class AppPreferencesState {
  const AppPreferencesState({
    required this.language,
    required this.audioEnabled,
    required this.audioConfigured,
    required this.onboardingSeen,
  });

  /// `null` au tout premier lancement tant que l'utilisateur n'a pas choisi.
  final AppLanguage? language;
  final bool audioEnabled;
  final bool audioConfigured;
  final bool onboardingSeen;

  AppLanguage get effectiveLanguage => language ?? AppLanguage.fr;

  AppPreferencesState copyWith({
    AppLanguage? language,
    bool? audioEnabled,
    bool? audioConfigured,
    bool? onboardingSeen,
  }) => AppPreferencesState(
    language: language ?? this.language,
    audioEnabled: audioEnabled ?? this.audioEnabled,
    audioConfigured: audioConfigured ?? this.audioConfigured,
    onboardingSeen: onboardingSeen ?? this.onboardingSeen,
  );
}

class AppPreferencesRepository {
  static const languageKey = 'app_language_code';
  static const audioEnabledKey = 'app_audio_enabled';
  static const audioConfiguredKey = 'app_audio_configured';
  static const onboardingSeenKey = 'onboarding_seen';

  Future<AppPreferencesState> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return AppPreferencesState(
        language: AppLanguage.fromCode(prefs.getString(languageKey)),
        audioEnabled: prefs.getBool(audioEnabledKey) ?? true,
        audioConfigured: prefs.getBool(audioConfiguredKey) ?? false,
        onboardingSeen: prefs.getBool(onboardingSeenKey) ?? false,
      );
    } catch (_) {
      return const AppPreferencesState(
        language: null,
        audioEnabled: true,
        audioConfigured: false,
        onboardingSeen: false,
      );
    }
  }

  Future<void> saveLanguage(AppLanguage language) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(languageKey, language.code);
    } catch (_) {}
  }

  Future<void> saveAudioEnabled(
    bool enabled, {
    bool markConfigured = true,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(audioEnabledKey, enabled);
      if (markConfigured) {
        await prefs.setBool(audioConfiguredKey, true);
      }
    } catch (_) {}
  }

  Future<void> markOnboardingSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(onboardingSeenKey, true);
    } catch (_) {}
  }
}

final appPreferencesRepositoryProvider = Provider<AppPreferencesRepository>(
  (ref) => AppPreferencesRepository(),
);

class AppPreferencesController
    extends StateNotifier<AsyncValue<AppPreferencesState>> {
  AppPreferencesController(this._repository) : super(const AsyncLoading()) {
    _load();
  }

  final AppPreferencesRepository _repository;
  int _revision = 0;

  Future<AppPreferencesState> ensureLoaded() async {
    final current = state.asData?.value;
    if (current != null) return current;
    return _load();
  }

  Future<AppPreferencesState> _load() async {
    final rev = _revision;
    final loaded = await _repository.load();
    if (mounted && rev == _revision) {
      state = AsyncData(loaded);
    }
    return state.asData?.value ?? loaded;
  }

  Future<void> setLanguage(AppLanguage language) async {
    _revision++;
    final current =
        state.asData?.value ??
        const AppPreferencesState(
          language: null,
          audioEnabled: true,
          audioConfigured: false,
          onboardingSeen: false,
        );
    state = AsyncData(current.copyWith(language: language));
    await _repository.saveLanguage(language);
  }

  Future<void> setAudioEnabled(
    bool enabled, {
    bool markConfigured = true,
  }) async {
    _revision++;
    final current =
        state.asData?.value ??
        const AppPreferencesState(
          language: null,
          audioEnabled: true,
          audioConfigured: false,
          onboardingSeen: false,
        );
    state = AsyncData(
      current.copyWith(
        audioEnabled: enabled,
        audioConfigured: markConfigured ? true : current.audioConfigured,
      ),
    );
    await _repository.saveAudioEnabled(enabled, markConfigured: markConfigured);
  }

  Future<void> markOnboardingSeen() async {
    _revision++;
    final current =
        state.asData?.value ??
        const AppPreferencesState(
          language: null,
          audioEnabled: true,
          audioConfigured: false,
          onboardingSeen: false,
        );
    state = AsyncData(current.copyWith(onboardingSeen: true));
    await _repository.markOnboardingSeen();
  }
}

final appPreferencesProvider =
    StateNotifierProvider<
      AppPreferencesController,
      AsyncValue<AppPreferencesState>
    >(
      (ref) =>
          AppPreferencesController(ref.watch(appPreferencesRepositoryProvider)),
    );

final currentLanguageProvider = Provider<AppLanguage>((ref) {
  return ref.watch(appPreferencesProvider).asData?.value.effectiveLanguage ??
      AppLanguage.fr;
});

final appStringsProvider = Provider<AppStrings>((ref) {
  return AppStrings.of(ref.watch(currentLanguageProvider));
});

/// Muet tant que les préférences ne sont pas chargées : on ne parle jamais
/// avant de connaître le choix de l'utilisateur.
final audioEnabledProvider = Provider<bool>((ref) {
  return ref.watch(appPreferencesProvider).asData?.value.audioEnabled ?? false;
});
