/// Nom de pays comparable : minuscules, sans accents ni apostrophes
/// (« Côte d'Ivoire » → « cote d ivoire »).
String normalizeCountryName(String name) {
  var result = name.trim().toLowerCase();
  const groups = {
    'àâäáã': 'a',
    'éèêë': 'e',
    'îïí': 'i',
    'ôöó': 'o',
    'ùûüú': 'u',
    'ç': 'c',
  };
  for (final entry in groups.entries) {
    for (final letter in entry.key.split('')) {
      result = result.replaceAll(letter, entry.value);
    }
  }
  return result
      .replaceAll(RegExp(r"[’'\-]"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
}
