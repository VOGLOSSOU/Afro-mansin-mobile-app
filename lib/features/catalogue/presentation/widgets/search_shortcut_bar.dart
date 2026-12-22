import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../../preferences/data/app_preferences.dart';
import '../catalogue_routes.dart';

/// Barre de recherche de la maquette, présente sur l'accueil et en haut des
/// écrans du catalogue. Un appui ouvre la recherche (plantes, noms locaux,
/// maladies) ; le micro ouvre la recherche vocale.
class SearchShortcutBar extends ConsumerWidget {
  const SearchShortcutBar({super.key, this.compact = false});

  /// Version plus basse, pour le haut des écrans du catalogue.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final height = compact ? 46.0 : 54.0;

    void open(String route) {
      ref.read(audioGuideProvider).stop();
      context.push(route);
    }

    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: strings.searchPlaceholder,
            excludeSemantics: true,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: InkWell(
                key: const ValueKey('search-shortcut'),
                onTap: () => open(CatalogueRoutes.search),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Container(
                  height: height,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          strings.searchPlaceholder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Tooltip(
          message: strings.voiceSearchTooltip,
          child: Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              onTap: () => open(CatalogueRoutes.voice),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: SizedBox(
                width: height,
                height: height,
                child: const Icon(
                  Icons.mic_rounded,
                  color: AppColors.textOnPrimary,
                  size: 26,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
