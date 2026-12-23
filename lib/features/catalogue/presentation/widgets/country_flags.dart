import '../../domain/catalogue_text.dart';

/// Drapeaux embarqués (domaine public, assets/flags/, source flagcdn.com) des
/// pays de la maquette, retrouvés par le nom du pays renvoyé par l'API.
const _flagCodes = {
  'algerie': 'dz',
  'benin': 'bj',
  'burkina faso': 'bf',
  'cameroun': 'cm',
  'cote d ivoire': 'ci',
  'ghana': 'gh',
  'guinee': 'gn',
  'mali': 'ml',
  'maroc': 'ma',
  'niger': 'ne',
  'nigeria': 'ng',
  'senegal': 'sn',
  'togo': 'tg',
  'tunisie': 'tn',
  'zambie': 'zm',
};

/// Chemin du drapeau du pays, ou null si le pays n'en a pas d'embarqué.
String? flagAssetFor(String? countryName) {
  if (countryName == null) return null;
  final code = _flagCodes[normalizeCountryName(countryName)];
  return code == null ? null : 'assets/flags/$code.png';
}
