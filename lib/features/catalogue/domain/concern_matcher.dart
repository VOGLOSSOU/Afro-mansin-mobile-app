import 'catalogue.dart';

enum ConcernKind { emergency, disease, vitamin, plant }

class ConcernProposal {
  const ConcernProposal({
    required this.kind,
    required this.id,
    required this.title,
    required this.score,
    this.directScore = 0,
    this.subtitle,
    this.countryId,
  });

  final ConcernKind kind;
  final int id;
  final String title;
  final int score;

  /// Score obtenu avec les seuls mots dits et leurs formes fléchies
  /// (« constipé », « brûlé »), sans les rapprochements vagues (« ventre »).
  /// Seul ce score autorise une ouverture directe de la fiche.
  final int directScore;
  final String? subtitle;
  final int? countryId;
}

class ConcernResolution {
  const ConcernResolution({required this.proposals, this.directTarget});

  final List<ConcernProposal> proposals;

  /// Renseigné uniquement lorsqu'une seule orientation ressort nettement.
  final ConcernProposal? directTarget;
}

class ConcernMatcher {
  ConcernMatcher._();

  static String normalize(String input) {
    // Les accents de ton saisis à part (ɔ + ◌́) ne doivent pas couper le mot.
    var result = input
        .toLowerCase()
        .replaceAll(RegExp('[\u0300-\u036f]'), '')
        .trim();
    const replacements = {
      'àâäáãå': 'a',
      'éèêëɛẹ': 'e',
      'îïíì': 'i',
      'ôöóòõɔọ': 'o',
      'ùûüú': 'u',
      'ç': 'c',
      'ɖ': 'd',
      'ṣ': 's',
      'ǹ': 'n',
    };
    for (final entry in replacements.entries) {
      for (var i = 0; i < entry.key.length; i++) {
        result = result.replaceAll(entry.key[i], entry.value);
      }
    }
    return result
        .replaceAll(RegExp(r"[^a-z0-9\s]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static const _stopWords = <String>{
    'je',
    'jai',
    'ai',
    'mal',
    'au',
    'aux',
    'la',
    'le',
    'les',
    'un',
    'une',
    'de',
    'du',
    'des',
    'mon',
    'ma',
    'mes',
    'pour',
    'avec',
    'sur',
    'dans',
    'qui',
    'que',
    'est',
    'suis',
    'pas',
    'me',
    'se',
    'et',
    'ou',
    'en',
    'ce',
    'cette',
    'my',
    'have',
    'has',
    'for',
    'with',
    'the',
    'and',
    'am',
    'feel',
    'pain',
    'need',
  };

  /// Formes du nom de la maladie elle-même : la personne nomme le problème,
  /// une ouverture directe de la fiche est acceptable.
  static const _inflections = <String, List<String>>{
    'constipe': ['constipation'],
    'constipee': ['constipation'],
    'constipated': ['constipation'],
    'brule': ['brulure'],
    'brulee': ['brulure'],
    'bruler': ['brulure'],
    'brulures': ['brulure'],
    'burn': ['brulure'],
    'burned': ['brulure'],
    'saigne': ['hemorragie'],
    'saignement': ['hemorragie'],
    'bleed': ['hemorragie'],
    'bleeding': ['hemorragie'],
    'tousse': ['toux'],
    'tousser': ['toux'],
    'cough': ['toux'],
    'vitamin': ['vitamine'],
  };

  /// Rapprochements vagues : un symptôme peut avoir d'autres causes (un mal
  /// de ventre n'est pas forcément une constipation). Ils ne servent qu'à
  /// proposer des fiches, jamais à en ouvrir une directement.
  static const _relatedHints = <String, List<String>>{
    'ventre': ['constipation'],
    'digestion': ['constipation'],
    'selles': ['constipation'],
    'toilette': ['constipation'],
    'toilettes': ['constipation'],
    'stomach': ['constipation'],
    'belly': ['constipation'],
    'feu': ['brulure'],
    'flamme': ['brulure'],
    'bouillante': ['brulure'],
    'scald': ['brulure'],
    'sang': ['hemorragie'],
    'fatigue': ['vitamine'],
    'carence': ['vitamine'],
    'immunite': ['vitamine'],
    'orange': ['vitamine', 'oranger'],
  };

  static ConcernResolution resolve({
    required String query,
    required List<Condition> conditions,
    required List<Vitamin> vitamins,
    required List<Plant> plants,
    int? countryId,
  }) {
    final normalizedQuery = normalize(query);
    if (normalizedQuery.isEmpty) {
      return const ConcernResolution(proposals: []);
    }

    final tokens = normalizedQuery
        .split(' ')
        .where((w) => w.length >= 2 && !_stopWords.contains(w))
        .toList();

    final directTerms = <String>{...tokens};
    for (final token in tokens) {
      directTerms.addAll(_inflections[token] ?? const []);
    }
    final expandedTerms = <String>{...directTerms};
    for (final token in tokens) {
      expandedTerms.addAll(_relatedHints[token] ?? const []);
    }

    void scoreBoth(
      List<String> primaryFields,
      List<String> secondaryFields,
      void Function(int score, int directScore) add,
    ) {
      final score = _scoreFields(
        normalizedQuery: normalizedQuery,
        terms: expandedTerms,
        primaryFields: primaryFields,
        secondaryFields: secondaryFields,
      );
      if (score < 45) return;
      final directScore = _scoreFields(
        normalizedQuery: normalizedQuery,
        terms: directTerms,
        primaryFields: primaryFields,
        secondaryFields: secondaryFields,
      );
      add(score, directScore);
    }

    final proposals = <ConcernProposal>[];

    for (final condition in conditions) {
      scoreBoth(
        [condition.name],
        [if (condition.hygiene != null) condition.hygiene!],
        (score, directScore) => proposals.add(
          ConcernProposal(
            kind: condition.isEmergency
                ? ConcernKind.emergency
                : ConcernKind.disease,
            id: condition.id,
            title: condition.name,
            subtitle: condition.countryName,
            countryId: condition.countryId,
            score: score + (condition.isEmergency ? 5 : 0),
            directScore: directScore,
          ),
        ),
      );
    }

    for (final vitamin in vitamins) {
      scoreBoth(
        [vitamin.name],
        const [],
        (score, directScore) => proposals.add(
          ConcernProposal(
            kind: ConcernKind.vitamin,
            id: vitamin.id,
            title: vitamin.name,
            subtitle: vitamin.countryName,
            countryId: vitamin.countryId,
            score: score,
            directScore: directScore,
          ),
        ),
      );
    }

    for (final plant in plants) {
      final localNames = plant.localNames.map((n) => n.name).toList();
      scoreBoth(
        [plant.name, ...localNames],
        [
          plant.scientificName,
          if (plant.description != null) plant.description!,
          if (plant.usefulPart != null) plant.usefulPart!,
        ],
        (score, directScore) => proposals.add(
          ConcernProposal(
            kind: ConcernKind.plant,
            id: plant.id,
            title: plant.name,
            subtitle: plant.scientificName,
            countryId: countryId,
            score: score,
            directScore: directScore,
          ),
        ),
      );
    }

    proposals.sort((a, b) => b.score.compareTo(a.score));

    ConcernProposal? directTarget;
    if (proposals.length == 1 && proposals.first.directScore >= 70) {
      directTarget = proposals.first;
    }

    return ConcernResolution(proposals: proposals, directTarget: directTarget);
  }

  static int _scoreFields({
    required String normalizedQuery,
    required Set<String> terms,
    required List<String> primaryFields,
    required List<String> secondaryFields,
  }) {
    var best = 0;

    for (final raw in primaryFields) {
      final normField = normalize(raw);
      if (normField.isEmpty) continue;

      if (normField == normalizedQuery) {
        best = best < 130 ? 130 : best;
      } else if (normField.contains(normalizedQuery) ||
          (normalizedQuery.length >= 4 &&
              normalizedQuery.contains(normField))) {
        best = best < 105 ? 105 : best;
      }

      var tokenScore = 0;
      final fieldWords = normField.split(' ');
      for (final term in terms) {
        if (fieldWords.contains(term)) {
          tokenScore += 70;
        } else if (term.length >= 4 &&
            (normField.contains(term) ||
                fieldWords.any((w) => w.length >= 4 && term.startsWith(w)))) {
          tokenScore += 55;
        }
      }
      if (tokenScore > best) best = tokenScore;
    }

    if (best < 45) {
      var secondaryScore = 0;
      for (final raw in secondaryFields) {
        final normField = normalize(raw);
        if (normField.isEmpty) continue;
        for (final term in terms) {
          if (term.length >= 4 && normField.contains(term)) {
            secondaryScore += 30;
          }
        }
      }
      if (secondaryScore > best) best = secondaryScore;
    }

    return best;
  }
}
