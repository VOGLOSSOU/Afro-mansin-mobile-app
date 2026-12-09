import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../features/preferences/data/app_preferences.dart';
import 'audio_guide_service.dart';

/// Lit [text] à l'ouverture de l'écran si l'audio est activé, et coupe la
/// lecture quand l'écran se ferme.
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ref.read(audioEnabledProvider)) return;
      _audio.speakText(widget.text, locale: widget.locale);
      _generation = _audio.generation;
    });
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
