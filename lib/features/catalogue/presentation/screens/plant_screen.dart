import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/audio/audio_widgets.dart';
import '../../../../core/i18n/app_strings.dart';
import '../../../../core/widgets/medical_disclaimer.dart';
import '../../domain/catalogue.dart';
import '../catalogue_routes.dart';
import '../catalogue_strings.dart';
import '../../../preferences/data/app_preferences.dart';
import '../controllers/catalogue_providers.dart';
import '../widgets/catalogue_widgets.dart';
import '../widgets/plant_media.dart';

class PlantScreen extends ConsumerWidget {
  const PlantScreen({
    super.key,
    required this.id,
    this.recipeId,
    this.countryId,
    this.fromVitamin = false,
  });
  final int id;
  final int? recipeId, countryId;
  final bool fromVitamin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = plantProvider(id);
    final recipeValue = recipeId == null
        ? null
        : ref.watch(recipeProvider(recipeId!));
    final strings = ref.watch(catalogueStringsProvider);
    final plantValue = ref.watch(provider);
    final language = ref.watch(currentLanguageProvider);
    return CataloguePage(
      title: strings.plantSheet,
      showDisclaimer: false,
      // Lu dès l'ouverture, où que soit le narratif dans la page.
      narration: plantNarration(
        plant: plantValue.asData?.value,
        recipe: recipeValue,
        language: language,
      ),
      narrationLocale: catalogueContentLocale,
      child: CatalogueAsync(
        value: plantValue,
        retry: () => ref.invalidate(provider),
        builder: (plant) => RefreshIndicator(
          onRefresh: () async {
            try {
              await Future.wait([
                ref.refresh(provider.future),
                if (recipeId != null)
                  ref.refresh(recipeProvider(recipeId!).future),
              ]);
            } catch (_) {
              // Les deux états AsyncValue affichent leurs erreurs et leurs boutons de reprise.
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      plant.name,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                  SpeakButton(
                    text: plant.name,
                    locale: catalogueContentLocale,
                    tooltip: '${strings.listen} : ${plant.name}',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(plant.scientificName, style: AppTypography.scientificName),
              if (plant.family != null)
                Text(
                  plant.family!,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              const SizedBox(height: AppSpacing.xl),
              const ContentLanguageNotice(),
              // Ordre de la maquette : noms locaux, ⚠️ Attention, narratif,
              // photos, description, recette, puis le reste de la fiche.
              _LocalNames(names: plant.localNames),
              CatalogueTextSection(
                title: strings.attention,
                text: plant.warning,
                warning: true,
              ),
              CatalogueTextSection(
                title: strings.contraindications,
                text: plant.contraindications,
                warning: true,
                showMissing: true,
              ),
              if (recipeValue?.asData?.value case final Recipe recipe
                  when recipe.plantId == plant.id)
                _Narrative(recipe: recipe),
              if (recipeId == null) const MedicalNotice(),
              PlantGallery(photos: plant.photos),
              if (fromVitamin)
                CatalogueTextSection(
                  title: strings.vitaminSourceTitle,
                  text: strings.vitaminSourceText,
                ),
              CatalogueTextSection(
                title: strings.description,
                text: plant.description,
              ),
              if (recipeValue != null)
                _RecipeSection(
                  value: recipeValue,
                  plantId: plant.id,
                  retry: () => ref.invalidate(recipeProvider(recipeId!)),
                ),
              CatalogueTextSection(
                title: strings.usefulPart,
                text: plant.usefulPart,
              ),
              CatalogueTextSection(
                title: strings.adverseEffects,
                text: plant.adverseEffects,
                warning: true,
                showMissing: true,
              ),
              CatalogueTextSection(
                title: strings.distribution,
                text: plant.distribution,
              ),
              CatalogueTextSection(
                title: strings.recognition,
                text: plant.recognition,
              ),
              if (recipeValue?.asData?.value case final Recipe recipe
                  when recipe.plantId == plant.id)
                _OtherPlantsForCondition(recipe: recipe),
              CatalogueTextSection(
                title: strings.reference,
                text: plant.reference,
              ),
              _OtherRecipes(
                plant: plant,
                currentRecipeId: recipeId,
                countryId: countryId,
                fromVitamin: fromVitamin,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocalNames extends ConsumerWidget {
  const _LocalNames({required this.names});
  final List<LocalName> names;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.localNamesTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          if (names.isEmpty) Text(strings.noLocalNames),
          for (final name in names)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.language,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        // Noto Sans pour tous les noms locaux, y compris les variantes multilignes.
                        SelectableText(
                          name.name,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                  if (name.audioUrl != null && isMediaUrl(name.audioUrl!))
                    RemoteAudioButton(
                      key: ValueKey('${name.language}:${name.audioUrl}'),
                      url: name.audioUrl!,
                      playTooltip: strings.playName(name.language),
                      pauseTooltip: strings.pauseName(name.language),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RecipeSection extends ConsumerWidget {
  const _RecipeSection({
    required this.value,
    required this.retry,
    required this.plantId,
  });
  final AsyncValue<Recipe> value;
  final VoidCallback retry;
  final int plantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    return value.when(
      skipLoadingOnRefresh: false,
      loading: () => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: strings.recipeLoading,
          ),
        ),
      ),
      error: (error, stack) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.errorMessage(error)),
            TextButton.icon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: Text(strings.retryRecipe),
            ),
          ],
        ),
      ),
      data: (recipe) {
        if (recipe.plantId != plantId) {
          return CatalogueTextSection(
            title: strings.recipeUnavailableTitle,
            text: strings.recipeMismatch,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RecipeHeader(
              label: strings.recipeTitle,
              condition: recipe.condition?.name ?? strings.plantIndication,
              emergency: recipe.condition?.isEmergency == true,
            ),
            const SizedBox(height: AppSpacing.lg),
            // Le narratif est affiché plus haut, juste après « Attention ».
            MedicalNotice(emergency: recipe.condition?.isEmergency == true),
            CatalogueTextSection(
              title: strings.preparation,
              text: recipe.preparation,
              showMissing: true,
            ),
            CatalogueTextSection(
              title: strings.dosage,
              text: recipe.dosage,
              showMissing: true,
            ),
            CatalogueTextSection(title: strings.dietRules, text: recipe.advice),
          ],
        );
      },
    );
  }
}

/// Texte continu de la recette, à écouter plutôt qu'à lire.
///
/// - Français : lu automatiquement si l'audio est activé, et via le bouton 🔊.
/// - Fɔngbè : texte fon affiché ; il ne s'écoute que si un enregistrement existe,
///   car le téléphone ne sait pas lire le fɔngbè. Sans texte fon, on montre le français.
/// - Anglais : le texte français, à la demande seulement (contenu non traduit).
class _Narrative extends ConsumerWidget {
  const _Narrative({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    final language = ref.watch(currentLanguageProvider);
    final fon = language == AppLanguage.fon ? recipe.narrativeFon : null;
    final text = fon ?? recipe.narrativeFr;
    if (text == null) return const SizedBox.shrink();

    final fonAudio = recipe.narrativeFonAudioUrl;
    final Widget? listenButton = fon != null
        ? (fonAudio != null && isMediaUrl(fonAudio)
              ? RemoteAudioButton(
                  key: ValueKey(fonAudio),
                  url: fonAudio,
                  playTooltip: strings.listenFon,
                  pauseTooltip: strings.pauseAudio,
                )
              : null)
        : SpeakButton(
            text: text,
            locale: catalogueContentLocale,
            tooltip: '${strings.listen} : ${strings.narrativeTitle}',
          );

    final box = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.narrativeTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              ?listenButton,
              // Copie le texte entier, même replié.
              CopyButton(title: strings.narrativeTitle, text: text),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          // Début du texte seulement, « Lire la suite » pour le reste. La voix,
          // elle, lit toujours le texte entier.
          CollapsibleText(
            text: text,
            moreLabel: strings.readMore,
            lessLabel: strings.readLess,
          ),
          if (fon != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              ref.watch(appStringsProvider).fonDraftNotice,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );

    // La lecture automatique est faite par la page (plantNarration).
    return box;
  }
}

/// « Autres plantes contre la même maladie » (maquette), dans le même pays.
class _OtherPlantsForCondition extends ConsumerWidget {
  const _OtherPlantsForCondition({required this.recipe});
  final Recipe recipe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    // Section secondaire : en chargement ou en erreur, on ne l'affiche pas
    // (la fiche reste complète sans elle).
    final condition = ref
        .watch(conditionProvider(recipe.conditionId))
        .asData
        ?.value;
    if (condition == null) return const SizedBox.shrink();
    final others = condition.recipes
        .where((r) => r.plantId != recipe.plantId && r.plant != null)
        .toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.otherPlantsForCondition,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (others.isEmpty) Text(strings.noOtherPlants),
          for (final other in others)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: PlantTile(
                plant: other.plant!,
                onTap: () => context.push(
                  CatalogueRoutes.plant(
                    other.plantId,
                    recipeId: other.id,
                    countryId: condition.countryId,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OtherRecipes extends ConsumerWidget {
  const _OtherRecipes({
    required this.plant,
    required this.currentRecipeId,
    required this.countryId,
    required this.fromVitamin,
  });
  final Plant plant;
  final int? currentRecipeId, countryId;
  final bool fromVitamin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    final recipes = plant.recipes
        .where(
          (r) =>
              r.id != currentRecipeId &&
              (countryId == null || r.condition?.countryId == countryId),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          currentRecipeId == null
              ? strings.recipesByDisease
              : strings.otherRecipes,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (fromVitamin && recipes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              strings.vitaminRecipesNote,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        if (recipes.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Text(
              currentRecipeId == null
                  ? strings.noRecipes
                  : strings.noOtherRecipes,
            ),
          ),
        for (final recipe in recipes)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: CatalogueTile(
              title: recipe.condition?.name ?? strings.openRecipe,
              subtitle: recipe.condition?.countryName,
              emergency: recipe.condition?.isEmergency == true,
              onTap: () => context.push(
                CatalogueRoutes.plant(
                  plant.id,
                  recipeId: recipe.id,
                  countryId: recipe.condition?.countryId ?? countryId,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Ce que la fiche plante lit à l'ouverture (contenu en français) :
/// - interface en français : le narratif de la recette, sinon le nom et la description ;
/// - anglais ou fɔngbè : le nom de la plante (le narratif reste à la demande,
///   et le fɔngbè ne s'écoute que par enregistrement).
/// Vide tant que la plante (et la recette attendue) ne sont pas chargées.
String plantNarration({
  required Plant? plant,
  required AsyncValue<Recipe>? recipe,
  required AppLanguage language,
}) {
  if (plant == null) return '';
  if (recipe != null && recipe.isLoading) return '';
  final narrative = recipe?.asData?.value;
  final narrativeFr = narrative != null && narrative.plantId == plant.id
      ? narrative.narrativeFr
      : null;
  if (language != AppLanguage.fr) return plant.name;
  return narrativeFr ??
      [plant.name, plant.description].whereType<String>().join('. ');
}

/// Coupe [text] à environ [limit] caractères, à la fin d'un mot, avec « … ».
/// Renvoie null si le texte est assez court pour être affiché en entier.
String? previewOf(String text, {int limit = 100}) {
  final clean = text.trim();
  // Petite marge : inutile de cacher seulement quelques mots.
  if (clean.length <= limit + 30) return null;
  var cut = clean.lastIndexOf(' ', limit);
  if (cut < limit ~/ 2) cut = limit;
  return '${clean.substring(0, cut).replaceAll(RegExp(r'[\s,;:.]+$'), '')}…';
}

/// Texte replié sur ses premiers mots, avec un bouton « Lire la suite » /
/// « Réduire ».
class CollapsibleText extends StatefulWidget {
  const CollapsibleText({
    super.key,
    required this.text,
    required this.moreLabel,
    required this.lessLabel,
    this.limit = 100,
  });
  final String text, moreLabel, lessLabel;
  final int limit;

  @override
  State<CollapsibleText> createState() => _CollapsibleTextState();
}

class _CollapsibleTextState extends State<CollapsibleText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    // Noto Sans (bodyLarge) : les caractères fon s'affichent correctement.
    final style = Theme.of(context).textTheme.bodyLarge;
    final preview = previewOf(widget.text, limit: widget.limit);
    if (preview == null) return SelectableText(widget.text, style: style);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: SelectableText(
            _expanded ? widget.text : preview,
            style: style,
          ),
        ),
        TextButton.icon(
          onPressed: () => setState(() => _expanded = !_expanded),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 44),
          ),
          iconAlignment: IconAlignment.end,
          icon: Icon(
            _expanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
          ),
          label: Text(_expanded ? widget.lessLabel : widget.moreLabel),
        ),
      ],
    );
  }
}

/// En-tête de la recette : annonce ce qui suit (préparation, posologie…) et
/// la maladie concernée, sur toute la largeur.
class _RecipeHeader extends StatelessWidget {
  const _RecipeHeader({
    required this.label,
    required this.condition,
    required this.emergency,
  });
  final String label, condition;
  final bool emergency;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = emergency ? AppColors.danger : AppColors.primaryDark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: emergency
            ? AppColors.danger.withValues(alpha: 0.07)
            : AppColors.primarySurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.local_cafe_outlined, color: color),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: textTheme.labelLarge?.copyWith(
                    color: color,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  condition,
                  style: textTheme.headlineMedium?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
