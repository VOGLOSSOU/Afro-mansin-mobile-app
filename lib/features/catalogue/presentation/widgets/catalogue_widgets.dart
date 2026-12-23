import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/api/public_api.dart';
import '../../../../core/audio/audio_widgets.dart';
import '../../../../core/widgets/medical_disclaimer.dart';
import '../../../preferences/data/app_preferences.dart';
import '../../../preferences/presentation/widgets/header_controls.dart';
import '../../domain/catalogue.dart';
import '../catalogue_routes.dart';
import '../catalogue_strings.dart';
import 'country_flags.dart';
import 'search_shortcut_bar.dart';

class CataloguePage extends StatelessWidget {
  const CataloguePage({
    super.key,
    required this.title,
    required this.child,
    this.showDisclaimer = true,
    this.showSearchBar = true,
    this.actions,
    this.narration,
    this.narrationLocale,
  });
  final String title;
  final Widget child;
  final bool showDisclaimer;

  /// Texte lu automatiquement à l'ouverture (si l'audio est activé), sans
  /// attendre le réseau. Vide : coupe la lecture de l'écran précédent et attend
  /// (le texte peut arriver avec les données). Null : l'écran gère sa voix.
  final String? narration;

  /// Langue de la voix ; par défaut celle de l'interface.
  final String? narrationLocale;

  /// Barre de recherche de la maquette en haut de l'écran (masquée sur les
  /// écrans de recherche, qui ont leur propre champ).
  final bool showSearchBar;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final page = _scaffold();
    if (narration == null) return page;
    return Consumer(
      builder: (context, ref, _) => ScreenNarration(
        text: narration!,
        locale:
            narrationLocale ?? ref.watch(catalogueStringsProvider).ttsLocale,
        child: page,
      ),
    );
  }

  Widget _scaffold() => Scaffold(
    appBar: AppBar(
      title: Text(title),
      actions: [...?actions, const HomeButton(), const SpeakerToggleButton()],
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          if (showSearchBar)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    0,
                  ),
                  child: SearchShortcutBar(compact: true),
                ),
              ),
            ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: child,
              ),
            ),
          ),
          if (showDisclaimer) ...[
            const Divider(height: 1, color: AppColors.border),
            const MedicalDisclaimer(),
          ],
        ],
      ),
    ),
  );
}

/// 🏠 de la maquette : retour direct à l'accueil depuis n'importe quel écran.
class HomeButton extends ConsumerWidget {
  const HomeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: ref.watch(catalogueStringsProvider).homeTooltip,
    onPressed: () => context.go(CatalogueRoutes.home),
    icon: const Icon(Icons.home_rounded, color: AppColors.primaryDark),
  );
}

class CatalogueAsync<T> extends ConsumerWidget {
  const CatalogueAsync({
    super.key,
    required this.value,
    required this.retry,
    required this.builder,
  });
  final AsyncValue<T> value;
  final VoidCallback retry;
  final Widget Function(T) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    return value.when(
      skipLoadingOnRefresh: false,
      loading: () => const CatalogueLoading(),
      error: (error, _) {
        final offline = error is ApiFailure && error.isOffline;
        return CatalogueMessage(
          icon: offline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
          title: offline ? strings.offlineTitle : strings.unavailableTitle,
          message: strings.errorMessage(error),
          action: retry,
        );
      },
      data: builder,
    );
  }
}

/// Indicateur de chargement. Si l'attente dépasse quelques secondes (réveil
/// du serveur gratuit), un message explique qu'il faut patienter.
class CatalogueLoading extends ConsumerStatefulWidget {
  const CatalogueLoading({super.key});

  static const slowAfter = Duration(seconds: 6);

  @override
  ConsumerState<CatalogueLoading> createState() => _CatalogueLoadingState();
}

class _CatalogueLoadingState extends ConsumerState<CatalogueLoading> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(CatalogueLoading.slowAfter, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(catalogueStringsProvider);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(semanticsLabel: strings.loading),
            if (_slow) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                strings.slowLoading,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CatalogueMessage extends ConsumerWidget {
  const CatalogueMessage({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.eco_outlined,
    this.action,
  });
  final String title, message;
  final IconData icon;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: AppColors.textSecondary),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: action,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(ref.watch(catalogueStringsProvider).retry),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Recherche locale dans une liste reçue ; aucun paramètre search non supporté.
class CatalogueList<T> extends ConsumerStatefulWidget {
  const CatalogueList({
    super.key,
    required this.items,
    required this.title,
    required this.subtitle,
    required this.searchLabel,
    required this.searchText,
    required this.itemBuilder,
    required this.emptyMessage,
    required this.refresh,
    this.country,
  });
  final List<T> items;
  final String title, subtitle, searchLabel, emptyMessage;

  /// Pays affiché dans le bandeau : son drapeau sert de fond.
  final String? country;
  final String Function(T) searchText;
  final Widget Function(T) itemBuilder;
  final Future<void> Function() refresh;

  @override
  ConsumerState<CatalogueList<T>> createState() => _CatalogueListState<T>();
}

class _CatalogueListState<T> extends ConsumerState<CatalogueList<T>> {
  @override
  Widget build(BuildContext context) {
    // Pas de second champ de recherche : la barre du haut de chaque écran
    // ouvre la recherche (plantes, noms locaux, maladies).
    final items = widget.items;
    // La consigne est lue par la page (CataloguePage.narration), dès l'ouverture.
    return RefreshIndicator(
      onRefresh: widget.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          CatalogueHeading(
            title: widget.title,
            subtitle: widget.subtitle,
            flagAsset: flagAssetFor(widget.country),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text(
                widget.emptyMessage,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: widget.itemBuilder(item),
            ),
        ],
      ),
    );
  }
}

String normalizeSearch(String value) {
  var result = value.toLowerCase();
  const groups = {
    'àâäáãå': 'a',
    'éèêë': 'e',
    'îïíì': 'i',
    'ôöóòõ': 'o',
    'ùûüú': 'u',
    'ç': 'c',
  };
  for (final group in groups.entries) {
    for (final letter in group.key.characters) {
      result = result.replaceAll(letter, group.value);
    }
  }
  return result;
}

class CatalogueHeading extends StatelessWidget {
  const CatalogueHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.emergency = false,
    this.flagAsset,
  });
  final String title, subtitle;
  final bool emergency;

  /// Drapeau du pays en fond du bandeau, en transparence.
  final String? flagAsset;

  @override
  Widget build(BuildContext context) =>
      flagAsset == null ? _plain(context) : _withFlag(context, flagAsset!);

  Widget _withFlag(BuildContext context, String asset) {
    final textTheme = Theme.of(context).textTheme;
    // Drapeau en transparence sur le fond clair du bandeau : ni ombre ni
    // assombrissement, le texte garde ses couleurs habituelles.
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: ColoredBox(
        color: AppColors.primarySurface,
        child: Stack(
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0.3,
                child: Image.asset(
                  asset,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.headlineLarge?.copyWith(
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(subtitle, style: textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _plain(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.xl),
    decoration: BoxDecoration(
      color: emergency
          ? AppColors.danger.withValues(alpha: 0.07)
          : AppColors.primarySurface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            color: emergency ? AppColors.danger : AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}

class CatalogueTile extends StatelessWidget {
  const CatalogueTile({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.scientificName,
    this.icon = Icons.eco_outlined,
    this.emergency = false,
    this.speakTitle = true,
  });
  final String title;
  final String? subtitle, scientificName;
  final IconData icon;
  final bool emergency;
  final VoidCallback onTap;

  /// Bouton 🔊 qui lit le titre (un nom venu de l'API, donc en français).
  final bool speakTitle;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      side: const BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(
              icon,
              color: emergency ? AppColors.danger : AppColors.primary,
              size: 30,
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  if (scientificName != null)
                    Text(scientificName!, style: AppTypography.scientificName),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
            if (speakTitle)
              Consumer(
                builder: (context, ref, _) => SpeakButton(
                  text: title,
                  locale: catalogueContentLocale,
                  tooltip:
                      '${ref.watch(catalogueStringsProvider).listen} : $title',
                ),
              )
            else
              const SizedBox(width: AppSpacing.sm),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    ),
  );
}

class PlantTile extends StatelessWidget {
  const PlantTile({super.key, required this.plant, required this.onTap});
  final Plant plant;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => CatalogueTile(
    title: plant.name,
    scientificName: plant.scientificName,
    onTap: onTap,
  );
}

class CatalogueTextSection extends ConsumerWidget {
  const CatalogueTextSection({
    super.key,
    required this.title,
    this.text,
    this.warning = false,
    this.showMissing = false,
  });
  final String title;
  final String? text;
  final bool warning, showMissing;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (text == null && !showMissing) return const SizedBox.shrink();
    final strings = ref.watch(catalogueStringsProvider);
    // En français, le titre est lu avant le texte ; sinon seul le contenu
    // (français) est lu, pour ne pas mélanger deux langues dans une même voix.
    final spoken = strings.ttsLocale == catalogueContentLocale
        ? '$title. $text'
        : text;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Container(
        width: double.infinity,
        padding: warning
            ? const EdgeInsets.all(AppSpacing.lg)
            : EdgeInsets.zero,
        decoration: warning
            ? BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.25),
                ),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: warning ? AppColors.danger : null,
                    ),
                  ),
                ),
                if (text != null && spoken != null)
                  SpeakButton(
                    text: spoken,
                    locale: catalogueContentLocale,
                    tooltip: '${strings.listen} : $title',
                    color: warning ? AppColors.danger : AppColors.accent,
                  ),
                if (text != null)
                  CopyButton(
                    title: title,
                    text: text!,
                    color: warning ? AppColors.danger : AppColors.textSecondary,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SelectableText(
              text ?? strings.notProvided,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

/// Copie le titre et le texte d'une section dans le presse-papiers (pour les
/// coller dans un message), et confirme par un petit message.
class CopyButton extends ConsumerWidget {
  const CopyButton({
    super.key,
    required this.title,
    required this.text,
    this.color = AppColors.textSecondary,
  });
  final String title, text;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    return IconButton(
      tooltip: strings.copySection(title),
      color: color,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: const Icon(Icons.copy_rounded, size: 20),
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: '$title\n$text'));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(strings.copied),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
      },
    );
  }
}

/// Signale que le contenu de l'API est en français quand l'interface ne l'est pas.
class ContentLanguageNotice extends ConsumerWidget {
  const ContentLanguageNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(appStringsProvider).contentLanguageNotice;
    if (notice == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.translate_rounded, color: AppColors.primaryDark),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(notice, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
