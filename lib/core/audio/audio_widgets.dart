import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../features/preferences/data/app_preferences.dart';
import 'audio_guide_service.dart';

/// Lecture automatique d'un écran, si l'audio est activé :
/// - à l'ouverture, [text] est lu tout de suite (sans attendre le réseau) ;
/// - [text] vide : l'écran coupe la lecture de l'écran précédent et attend ;
/// - quand [text] change (données arrivées, ex. narratif d'une plante), le
///   nouveau texte est lu ;
/// - à la fermeture, la lecture de cet écran est coupée (pas celle du suivant).
class ScreenNarration extends ConsumerStatefulWidget {
  const ScreenNarration({
    super.key,
    required this.text,
    required this.locale,
    required this.child,
  });

  final String text;
  final String locale;
  final Widget child;

  @override
  ConsumerState<ScreenNarration> createState() => _ScreenNarrationState();
}

class _ScreenNarrationState extends ConsumerState<ScreenNarration> {
  late final AudioGuideService _audio;
  int? _generation;

  @override
  void initState() {
    super.initState();
    _audio = ref.read(audioGuideProvider);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _narrate(opening: true),
    );
  }

  @override
  void didUpdateWidget(ScreenNarration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.locale != widget.locale) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _narrate());
    }
  }

  Future<void> _narrate({bool opening = false}) async {
    if (!mounted) return;
    // Préférences pas encore chargées (écran ouvert très tôt) : attendre de
    // connaître le choix « audio activé » plutôt que de rester muet.
    if (ref.read(appPreferencesProvider).isLoading) {
      await ref.read(appPreferencesProvider.notifier).ensureLoaded();
      if (!mounted) return;
    }
    if (!ref.read(audioEnabledProvider)) return;
    final text = widget.text.trim();
    if (text.isEmpty) {
      // Nouvel écran sans texte prêt : ne pas laisser parler l'écran d'avant.
      if (opening) {
        _audio.stop();
        _generation = _audio.generation;
      }
      return;
    }
    _audio.speakText(text, locale: widget.locale);
    _generation = _audio.generation;
  }

  @override
  void dispose() {
    final generation = _generation;
    if (generation != null) _audio.stopIfCurrent(generation);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Petit bouton 🔊 qui lit un texte à la demande, même si la narration
/// automatique est coupée (c'est un geste explicite de l'utilisateur).
class SpeakButton extends ConsumerWidget {
  const SpeakButton({
    super.key,
    required this.text,
    required this.locale,
    required this.tooltip,
    this.color = AppColors.accent,
  });

  final String text;
  final String locale;
  final String tooltip;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: tooltip,
    color: color,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    onPressed: () =>
        ref.read(audioGuideProvider).speakText(text, locale: locale),
    icon: const Icon(Icons.volume_up_rounded),
  );
}
