import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../../../core/audio/audio_widgets.dart';
import '../../../../core/audio/voice_input_service.dart';
import '../../../../core/i18n/app_strings.dart';
import '../../../preferences/data/app_preferences.dart';
import '../../domain/catalogue.dart';
import '../../domain/concern_matcher.dart';
import '../catalogue_routes.dart';
import '../catalogue_strings.dart';
import '../controllers/catalogue_providers.dart';
import '../controllers/country_selection.dart';
import '../widgets/catalogue_widgets.dart';

class VoiceConcernScreen extends ConsumerStatefulWidget {
  const VoiceConcernScreen({super.key});

  @override
  ConsumerState<VoiceConcernScreen> createState() => _VoiceConcernScreenState();
}

class _VoiceConcernScreenState extends ConsumerState<VoiceConcernScreen> {
  final _textController = TextEditingController();
  late final VoiceInputService _voice;
  bool _listening = false;
  bool _micUnavailable = false;
  bool _notUnderstood = false;
  String _submittedQuery = '';
  String? _lastAutoNavigatedQuery;

  @override
  void initState() {
    super.initState();
    _voice = ref.read(voiceInputProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(audioEnabledProvider)) {
        final lang = ref.read(currentLanguageProvider);
        final strings = ref.read(catalogueStringsProvider);
        ref
            .read(audioGuideProvider)
            .playPrompt(
              language: lang,
              assetKey: AudioAssetKeys.voicePrompt,
              fallbackText: strings.voicePrompt,
              enabled: true,
            );
      }
    });
  }

  @override
  void dispose() {
    _voice.cancel();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _voice.stop();
      if (mounted) setState(() => _listening = false);
      _applyQuery(_textController.text, allowAutoNavigate: true);
      return;
    }

    await ref.read(audioGuideProvider).stop();
    if (!mounted) return;
    setState(() {
      _listening = true;
      _micUnavailable = false;
      _notUnderstood = false;
    });

    final lang = ref.read(currentLanguageProvider);
    final started = await _voice.start(
      localeId: lang.speechLocale,
      onResult: (words, isFinal) {
        if (!mounted) return;
        _textController.text = words;
        _textController.selection = TextSelection.collapsed(
          offset: words.length,
        );
        setState(() {
          _submittedQuery = words;
          if (isFinal) _listening = false;
        });
        if (isFinal) {
          _applyQuery(words, allowAutoNavigate: true);
        }
      },
      onListeningDone: () {
        if (!mounted) return;
        if (_listening) {
          setState(() => _listening = false);
          _applyQuery(_textController.text, allowAutoNavigate: true);
        }
      },
      onError: (errorMessage) {
        if (!mounted) return;
        final retryable = VoiceInputService.isRetryableError(errorMessage);
        setState(() {
          _listening = false;
          _micUnavailable = !retryable;
          _notUnderstood = retryable;
        });
      },
    );

    if (!started && mounted) {
      setState(() {
        _listening = false;
        _micUnavailable = true;
      });
    }
  }

  void _applyQuery(String raw, {required bool allowAutoNavigate}) {
    final query = raw.trim();
    setState(() => _submittedQuery = query);
    if (query.isEmpty) return;

    final countryId = ref.read(selectedCountryProvider).asData?.value?.id;
    final snapshot = ref.read(voiceCatalogueProvider(countryId)).asData?.value;
    if (snapshot == null) return;

    final resolution = ConcernMatcher.resolve(
      query: query,
      conditions: snapshot.conditions,
      vitamins: snapshot.vitamins,
      plants: snapshot.plants,
      countryId: countryId,
    );

    if (allowAutoNavigate &&
        resolution.directTarget != null &&
        _lastAutoNavigatedQuery != query) {
      _lastAutoNavigatedQuery = query;
      _openProposal(resolution.directTarget!);
      return;
    }

    // Pas de voix du téléphone en fɔngbè : le message reste affiché à l'écran.
    if (resolution.proposals.isEmpty &&
        ref.read(audioEnabledProvider) &&
        ref.read(currentLanguageProvider).supportsTtsFallback) {
      final strings = ref.read(catalogueStringsProvider);
      ref
          .read(audioGuideProvider)
          .speakText(strings.voiceNoMatch, locale: strings.ttsLocale);
    }
  }

  void _openProposal(ConcernProposal proposal) {
    ref.read(audioGuideProvider).stop();
    final route = switch (proposal.kind) {
      ConcernKind.emergency || ConcernKind.disease => CatalogueRoutes.condition(
        proposal.id,
        proposal.countryId ?? 0,
      ),
      ConcernKind.vitamin => CatalogueRoutes.vitamin(
        proposal.id,
        proposal.countryId ?? 0,
      ),
      ConcernKind.plant => CatalogueRoutes.plant(
        proposal.id,
        countryId: proposal.countryId,
      ),
    };
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(catalogueStringsProvider);
    final language = ref.watch(currentLanguageProvider);
    final countryId = ref.watch(selectedCountryProvider).asData?.value?.id;
    final catalogueValue = ref.watch(voiceCatalogueProvider(countryId));

    return CataloguePage(
      title: strings.voiceTitle,
      // Cet écran a son propre champ : pas de seconde barre de recherche.
      showSearchBar: false,
      child: CatalogueAsync(
        value: catalogueValue,
        retry: () => ref.invalidate(voiceCatalogueProvider(countryId)),
        builder: (snapshot) {
          final resolution = ConcernMatcher.resolve(
            query: _submittedQuery,
            conditions: snapshot.conditions,
            vitamins: snapshot.vitamins,
            plants: snapshot.plants,
            countryId: countryId,
          );

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              if (language == AppLanguage.fon)
                Container(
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
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          strings.voiceFonNotice,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              _MicPanel(
                listening: _listening,
                prompt: _listening
                    ? strings.voiceListening
                    : strings.voicePrompt,
                hint: _listening ? strings.voiceTapToStop : null,
                onTap: _toggleMic,
                replayPrompt: () => ref
                    .read(audioGuideProvider)
                    .playPrompt(
                      language: language,
                      assetKey: AudioAssetKeys.voicePrompt,
                      fallbackText: strings.voicePrompt,
                      enabled: true,
                    ),
                replayTooltip: strings.listen,
              ),
              if (_micUnavailable || _notUnderstood) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _micUnavailable
                      ? strings.voiceUnavailable
                      : strings.voiceNotUnderstood,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.secondary),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (value) =>
                          _applyQuery(value, allowAutoNavigate: true),
                      decoration: InputDecoration(
                        labelText: strings.voiceInputLabel,
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: () => _applyQuery(
                        _textController.text,
                        allowAutoNavigate: true,
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(56, 54),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                      ),
                      child: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              if (_submittedQuery.isNotEmpty &&
                  resolution.proposals.isNotEmpty) ...[
                Text(
                  strings.voiceProposalsTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final proposal in resolution.proposals)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _ProposalCard(
                      proposal: proposal,
                      strings: strings,
                      onTap: () => _openProposal(proposal),
                    ),
                  ),
              ],
              if (_submittedQuery.isNotEmpty &&
                  resolution.proposals.isEmpty) ...[
                CatalogueMessage(
                  icon: Icons.search_off_rounded,
                  title: strings.noSearchResults,
                  message: strings.voiceNoMatch,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    // Raccourcis de l'accueil de la maquette.
                    OutlinedButton.icon(
                      onPressed: () => context.push(
                        CatalogueRoutes.section(CatalogueSection.maladies),
                      ),
                      icon: const Icon(Icons.medical_services_outlined),
                      label: Text(
                        strings.sectionLabel(CatalogueSection.maladies),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push(CatalogueRoutes.countryPlants),
                      icon: const Icon(Icons.eco_outlined),
                      label: Text(strings.countryPlantsTitle),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push(CatalogueRoutes.countryPicker),
                      icon: const Icon(Icons.place_outlined),
                      label: Text(strings.countryScreenTitle),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MicPanel extends StatelessWidget {
  const _MicPanel({
    required this.listening,
    required this.prompt,
    required this.onTap,
    required this.replayPrompt,
    required this.replayTooltip,
    this.hint,
  });

  final bool listening;
  final String prompt;
  final String? hint;
  final VoidCallback onTap;
  final VoidCallback replayPrompt;
  final String replayTooltip;

  @override
  Widget build(BuildContext context) {
    final activeColor = listening ? AppColors.danger : AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: listening
            ? AppColors.danger.withValues(alpha: 0.06)
            : AppColors.primarySurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        children: [
          Semantics(
            button: true,
            label: prompt,
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: listening ? 104 : 92,
                height: listening ? 104 : 92,
                decoration: BoxDecoration(
                  color: activeColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.28),
                      blurRadius: listening ? 20 : 10,
                      spreadRadius: listening ? 4 : 0,
                    ),
                  ],
                ),
                child: Icon(
                  listening ? Icons.stop_rounded : Icons.mic_rounded,
                  size: 44,
                  color: AppColors.textOnPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  prompt,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: listening ? AppColors.danger : AppColors.primaryDark,
                  ),
                ),
              ),
              IconButton(
                tooltip: replayTooltip,
                onPressed: replayPrompt,
                icon: const Icon(
                  Icons.volume_up_rounded,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (hint != null)
            Text(
              hint!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
        ],
      ),
    );
  }
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({
    required this.proposal,
    required this.strings,
    required this.onTap,
  });

  final ConcernProposal proposal;
  final CatalogueStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final emergency = proposal.kind == ConcernKind.emergency;
    final icon = switch (proposal.kind) {
      ConcernKind.emergency => Icons.emergency_outlined,
      ConcernKind.disease => Icons.healing_rounded,
      ConcernKind.vitamin => Icons.spa_outlined,
      ConcernKind.plant => Icons.eco_outlined,
    };
    final kindLabel = switch (proposal.kind) {
      ConcernKind.emergency => strings.voiceKindEmergency,
      ConcernKind.disease => strings.voiceKindDisease,
      ConcernKind.vitamin => strings.voiceKindVitamin,
      ConcernKind.plant => strings.voiceKindPlant,
    };

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: emergency
              ? AppColors.danger.withValues(alpha: 0.35)
              : AppColors.border,
        ),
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
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kindLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: emergency
                            ? AppColors.danger
                            : AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      proposal.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (proposal.subtitle != null)
                      Text(
                        proposal.subtitle!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                  ],
                ),
              ),
              SpeakButton(
                text: proposal.title,
                locale: catalogueContentLocale,
                tooltip: '${strings.listen} : ${proposal.title}',
              ),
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
}
