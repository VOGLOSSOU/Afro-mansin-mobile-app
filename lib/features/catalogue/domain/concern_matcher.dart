import 'catalogue.dart';

enum ConcernKind { emergency, disease, vitamin, plant }

class ConcernProposal {
  const ConcernProposal({
    required this.kind,
    required this.id,
    required this.title,
    required this.score,
    this.subtitle,
    this.countryId,
  });

  final ConcernKind kind;
  final int id;
  final String title;
  final int score;
  final String? subtitle;
  final int? countryId;
}

class ConcernResolution {
  const ConcernResolution({
    required this.proposals,
    this.directTarget,
  });

  final List<ConcernProposal> proposals;

  /// Renseigné uniquement lorsqu'une seule orientation ressort nettement.
  final ConcernProposal? directTarget;
}

class ConcernMatcher {
  ConcernMatcher._();

  static String normalize(String input) {
    var result = input.toLowerCase().trim();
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
    return result.replaceAll(RegExp(r"[^a-z0-9\s]"), ' ').replaceAll(
      RegExp(r'\s+'),
      ' ',
    ).trim();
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

  static const _symptomHints = <String, List<String>>{
    'ventre': ['constipation'],
    'digestion': ['constipation'],
    'selles': ['constipation'],
    'toilette': ['constipation'],
    'toilettes': ['constipation'],
    'constipe': ['constipation'],
    'constipee': ['constipation'],
    'stomach': ['constipation'],
    'belly': ['constipation'],
    'constipated': ['constipation'],
    'brule': ['brulure'],
    'brulee': ['brulure'],
    'bruler': ['brulure'],
    'brulures': ['brulure'],
    'feu': ['brulure'],
    'flamme': ['brulure'],
    'bouillante': ['brulure'],
    'burn': ['brulure'],
    'burned': ['brulure'],
    'scald': ['brulure'],
    'saigne': ['hemorragie'],
    'saignement': ['hemorragie'],
    'sang': ['hemorragie'],
    'bleed': ['hemorragie'],
    'bleeding': ['hemorragie'],
    'tousse': ['toux'],
    'tousser': ['toux'],
    'cough': ['toux'],
    'fatigue': ['vitamine'],
    'carence': ['vitamine'],
    'immunite': ['vitamine'],
    'vitamin': ['vitamine'],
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

    final expandedTerms = <String>{...tokens};
    for (final token in tokens) {
      final hints = _symptomHints[token];
      if (hints != null) expandedTerms.addAll(hints);
    }

    final proposals = <ConcernProposal>[];

    for (final condition in conditions) {
      final score = _scoreFields(
        normalizedQuery: normalizedQuery,
        terms: expandedTerms,
        primaryFields: [condition.name],
        secondaryFields: [if (condition.hygiene != null) condition.hygiene!],
      );
      if (score >= 45) {
        proposals.add(
          ConcernProposal(
            kind: condition.isEmergency
                ? ConcernKind.emergency
                : ConcernKind.disease,
            id: condition.id,
            title: condition.name,
            subtitle: condition.countryName,
            countryId: condition.countryId,
            score: score + (condition.isEmergency ? 5 : 0),
          ),
        );
      }
    }

    for (final vitamin in vitamins) {
      final score = _scoreFields(
        normalizedQuery: normalizedQuery,
        terms: expandedTerms,
        primaryFields: [vitamin.name],
        secondaryFields: const [],
      );
      if (score >= 45) {
        proposals.add(
          ConcernProposal(
            kind: ConcernKind.vitamin,
            id: vitamin.id,
            title: vitamin.name,
            subtitle: vitamin.countryName,
            countryId: vitamin.countryId,
            score: score,
          ),
        );
      }
    }

    for (final plant in plants) {
      final localNames = plant.localNames.map((n) => n.name).toList();
      final score = _scoreFields(
        normalizedQuery: normalizedQuery,
        terms: expandedTerms,
        primaryFields: [plant.name, ...localNames],
        secondaryFields: [
          plant.scientificName,
          if (plant.description != null) plant.description!,
          if (plant.usefulPart != null) plant.usefulPart!,
        ],
      );
      if (score >= 45) {
        proposals.add(
          ConcernProposal(
            kind: ConcernKind.plant,
            id: plant.id,
            title: plant.name,
            subtitle: plant.scientificName,
            countryId: countryId,
            score: score,
          ),
        );
      }
    }

    proposals.sort((a, b) => b.score.compareTo(a.score));

    ConcernProposal? directTarget;
    if (proposals.length == 1 && proposals.first.score >= 70) {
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
          (normalizedQuery.length >= 4 && normalizedQuery.contains(normField))) {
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
