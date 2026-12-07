import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../data/app_preferences.dart';

/// Bouton haut-parleur permanent dans le header pour activer ou couper l'audio.
class SpeakerToggleButton extends ConsumerWidget {
  const SpeakerToggleButton({super.key, this.onLightBackground = true});

  final bool onLightBackground;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(audioEnabledProvider);
    final strings = ref.watch(appStringsProvider);

    final activeColor = onLightBackground
        ? AppColors.primaryDark
        : AppColors.textOnPrimary;
    final mutedColor = onLightBackground
        ? AppColors.textSecondary
        : AppColors.textOnPrimary.withValues(alpha: 0.6);

    return IconButton(
      tooltip: enabled ? strings.speakerOnTooltip : strings.speakerOffTooltip,
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 40, minHeight: 48),
      onPressed: () async {
        final next = !enabled;
        if (!next) {
          await ref.read(audioGuideProvider).stop();
        }
        await ref
            .read(appPreferencesProvider.notifier)
            .setAudioEnabled(next, markConfigured: true);
      },
      icon: Icon(
        enabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        color: enabled ? activeColor : mutedColor,
      ),
    );
  }
}

/// Accès rapide au choix de la langue depuis le header.
class LanguageHeaderButton extends ConsumerWidget {
  const LanguageHeaderButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(currentLanguageProvider);
    final strings = ref.watch(appStringsProvider);

    return IconButton(
      tooltip: '${strings.changeLanguage} (${lang.shortName})',
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(minWidth: 40, minHeight: 48),
      onPressed: () {
        ref.read(audioGuideProvider).stop();
        context.push('${AppRoutes.language}?modifier=true');
      },
      icon: const Icon(
        Icons.translate_rounded,
        color: AppColors.primaryDark,
      ),
    );
  }
}
