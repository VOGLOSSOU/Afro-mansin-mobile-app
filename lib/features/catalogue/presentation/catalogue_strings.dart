import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/public_api.dart';
import '../../../core/i18n/app_strings.dart';
import '../../preferences/data/app_preferences.dart';
import '../domain/catalogue.dart';

/// Le contenu de l'API (noms, recettes, mises en garde) est rédigé en français :
/// il est toujours lu avec la voix française, quelle que soit la langue choisie.
const catalogueContentLocale = 'fr-FR';

/// Textes d'interface du catalogue (pas le contenu de l'API, qui reste en français).
///
/// Fɔngbè : on réutilise le français. Des titres comme « Contre-indications »
/// ne doivent pas être traduits sans validation par un locuteur natif.
abstract class CatalogueStrings {
  const CatalogueStrings();

  static CatalogueStrings of(AppLanguage lang) => switch (lang) {
    AppLanguage.en => const _CatalogueStringsEn(),
    AppLanguage.fr || AppLanguage.fon => const _CatalogueStringsFr(),
  };

  /// Voix du téléphone qui correspond à ces textes.
  String get ttsLocale;

  String sectionLabel(CatalogueSection section);

  // États génériques
  String get loading;
  String get slowLoading;
  String get offlineTitle;
  String get offlineMessage;
  String get unavailableTitle;
  String get timeoutMessage;
  String get notFoundMessage;
  String get unavailableMessage;
  String get retry;
  String resultsCount(int count);
  String get noSearchResults;
  String get notProvided;
  String get listen;

  // Pays
  String get chooseCountryTitle;
  String get chooseCountrySubtitle;
  String get searchCountry;
  String get noCountries;
  String get noCountryTitle;
  String get noCountryMessage;
  String get noCountryShort;
  String get retryCountries;
  String get changeCountry;
  String get countryNotSaved;
  String selectedCountrySemantics(String name);

  // Listes
  String get vitaminsSubtitle;
  String get searchVitamin;
  String get noVitamins;
  String get diseasesSubtitle;
  String get emergenciesSubtitle;
  String get searchDisease;
  String get searchEmergency;
  String get noDiseases;
  String get noEmergencies;

  // Maladie / urgence
  String get informationTitle;
  String get informationByCountry;
  String get knowFirst;
  String get hygieneRules;
  String get proposedPlants;
  String get nonPlantMethods;
  String get openMethod;
  String get comingSoonTitle;
  String get comingSoonMessage;

  // Vitamine
  String get plantSourcesTitle;
  String get yourCountry;
  String get plantSourcesSection;
  String get plantSourcesText;
  String get noPlantSources;

  // Méthode
  String get methodTitle;
  String get nonPlantMethod;
  String get firstAid;
  String get instructions;
  String get generalInformation;

  // Recherche
  String get searchTitle;
  String get findPlant;
  String get findPlantSubtitle;
  String get plantNameLabel;
  String get noPlants;

  // Fiche plante
  String get plantSheet;
  String get attention;
  String get vitaminSourceTitle;
  String get vitaminSourceText;
  String get localNamesTitle;
  String get noLocalNames;
  String get description;
  String get distribution;
  String get recognition;
  String get usefulPart;
  String get contraindications;
  String get adverseEffects;
  String get reference;
  String get recipeLoading;
  String get recipeError;
  String get retryRecipe;
  String get recipeUnavailableTitle;
  String get recipeMismatch;
  String get recipeTitle;
  String get plantIndication;
  String get preparation;
  String get dosage;
  String get dietRules;
  String get narrativeTitle;
  String get listenFon;
  String get pauseAudio;
  String get recipesByDisease;
  String get otherRecipes;
  String get vitaminRecipesNote;
  String get noRecipes;
  String get noOtherRecipes;
  String get openRecipe;

  // Médias
  String get noPhoto;
  String get photos;
  String photoLabel(String? type);
  String get photoUnavailable;
  String get enlargePhoto;
  String get readMore;
  String copySection(String title);
  String get copied;
  String get readLess;
  String get closePhoto;
  String photoPosition(int index, int total);
  String get audioUnavailable;
  String playName(String language);
  String pauseName(String language);

  // Liens
  String get pageNotFound;
  String get backHome;
  String get invalidLinkTitle;
  String get invalidContentTitle;
  String get invalidContentMessage;

  // Parcours de la maquette (Pays, Plantes du pays, recherche, fiche)
  String get countryScreenTitle;
  String get chooseCountryHeading;
  String get chooseCountryIntro;
  String get countryComingSoon;
  String plantCount(int count);
  String get countryPlantsTitle;
  String get countryPlantsIntro;
  String get noCountryPlants;
  String get searchHint;
  String get searchStart;
  String get searchDiseasesSection;
  String get searchPlantsSection;
  String get homeTooltip;
  String get otherPlantsForCondition;
  String get noOtherPlants;

  // Recherche vocale
  String get voiceTitle;
  String get voicePrompt;
  String get voiceListening;
  String get voiceTapToStop;
  String get voiceInputLabel;
  String get voiceSearchAction;
  String get voiceProposalsTitle;
  String get voiceNoMatch;
  String get voiceUnavailable;
  String get voiceNotUnderstood;
  String get voiceFonNotice;
  String get voiceKindEmergency;
  String get voiceKindDisease;
  String get voiceKindVitamin;
  String get voiceKindPlant;

  /// Message d'erreur affichable, sans détail technique, dans la langue choisie.
  String errorMessage(Object error) {
    if (error is ApiFailure) {
      if (error.isOffline) return offlineMessage;
      if (error.statusCode == 404) return notFoundMessage;
      if (error.isTimeout) return timeoutMessage;
    }
    return unavailableMessage;
  }
}

class _CatalogueStringsFr extends CatalogueStrings {
  const _CatalogueStringsFr();

  @override
  String get ttsLocale => 'fr-FR';
  @override
  String sectionLabel(CatalogueSection section) => switch (section) {
    CatalogueSection.maladies => 'Maladies',
    CatalogueSection.urgences => 'Urgences',
    CatalogueSection.vitamines => 'Vitamines',
  };

  @override
  String get loading => 'Chargement du catalogue';
  @override
  String get slowLoading =>
      'Le serveur démarre, cela peut prendre jusqu’à une minute…';
  @override
  String get offlineTitle => 'Pas de connexion internet';
  @override
  String get offlineMessage =>
      'Pas de connexion internet. Vérifiez votre connexion et réessayez.';
  @override
  String get unavailableTitle => 'Contenu indisponible';
  @override
  String get timeoutMessage => 'La connexion prend trop de temps. Réessayez.';
  @override
  String get notFoundMessage => 'Ce contenu n’est plus disponible.';
  @override
  String get unavailableMessage =>
      'Le catalogue est momentanément indisponible. Réessayez dans un instant.';
  @override
  String get retry => 'Réessayer';
  @override
  String resultsCount(int count) => '$count résultat${count == 1 ? '' : 's'}';
  @override
  String get noSearchResults => 'Aucun résultat pour cette recherche.';
  @override
  String get notProvided => 'Non renseigné';
  @override
  String get listen => 'Écouter';

  @override
  String get chooseCountryTitle => 'Choisissez votre pays';
  @override
  String get chooseCountrySubtitle =>
      'Découvrez les informations disponibles dans votre contrée.';
  @override
  String get searchCountry => 'Rechercher un pays';
  @override
  String get noCountries => 'Aucun pays disponible pour le moment.';
  @override
  String get noCountryTitle => 'Aucun pays disponible';
  @override
  String get noCountryMessage =>
      'Le catalogue sera accessible dès qu’un pays sera renseigné.';
  @override
  String get noCountryShort => 'Aucun pays';
  @override
  String get retryCountries => 'Réessayer de charger les pays';
  @override
  String get changeCountry => 'Changer de pays';
  @override
  String get countryNotSaved =>
      'Le pays est sélectionné pour cette session. Votre choix n’a pas pu être mémorisé.';
  @override
  String selectedCountrySemantics(String name) =>
      'Pays sélectionné : $name. Changer de pays';

  @override
  String get vitaminsSubtitle =>
      'Choisissez une vitamine pour découvrir ses plantes sources.';
  @override
  String get searchVitamin => 'Rechercher une vitamine';
  @override
  String get noVitamins => 'Aucune vitamine renseignée pour ce pays.';
  @override
  String get diseasesSubtitle => 'Choisissez une maladie ou un symptôme.';
  @override
  String get emergenciesSubtitle =>
      'Choisissez une urgence pour consulter les informations associées.';
  @override
  String get searchDisease => 'Rechercher une maladie';
  @override
  String get searchEmergency => 'Rechercher une urgence';
  @override
  String get noDiseases => 'Aucune maladie renseignée pour ce pays.';
  @override
  String get noEmergencies => 'Aucune urgence renseignée pour ce pays.';

  @override
  String get informationTitle => 'Informations';
  @override
  String get informationByCountry => 'Informations par pays';
  @override
  String get knowFirst => 'À savoir avant tout';
  @override
  String get hygieneRules => 'Règles d’hygiène';
  @override
  String get proposedPlants => 'Plantes proposées';
  @override
  String get nonPlantMethods => 'Méthodes non végétales';
  @override
  String get openMethod => 'Consulter la méthode';
  @override
  String get comingSoonTitle => 'Contenu à venir';
  @override
  String get comingSoonMessage =>
      'Aucune plante ou méthode renseignée pour le moment.';

  @override
  String get plantSourcesTitle => 'Plantes sources';
  @override
  String get yourCountry => 'Votre pays';
  @override
  String get plantSourcesSection => 'Sources végétales';
  @override
  String get plantSourcesText =>
      'Consultez les plantes associées à cette vitamine. Leur fiche permet de les reconnaître et de connaître leurs précautions.';
  @override
  String get noPlantSources =>
      'Aucune plante source renseignée pour cette vitamine.';

  @override
  String get methodTitle => 'Méthode';
  @override
  String get nonPlantMethod => 'Méthode non végétale';
  @override
  String get firstAid => 'Informations de premiers secours';
  @override
  String get instructions => 'Instructions et précautions';
  @override
  String get generalInformation => 'Informations générales';

  @override
  String get searchTitle => 'Recherche';
  @override
  String get findPlant => 'Trouver une plante';
  @override
  String get findPlantSubtitle =>
      'Recherchez dans les plantes du catalogue par nom français, scientifique ou local.';
  @override
  String get plantNameLabel => 'Nom d’une plante';
  @override
  String get noPlants => 'Aucune plante disponible pour le moment.';

  @override
  String get plantSheet => 'Fiche plante';
  @override
  String get attention => 'Attention';
  @override
  String get vitaminSourceTitle => 'Plante source de vitamine';
  @override
  String get vitaminSourceText =>
      'Cette fiche décrit la plante. Aucune préparation ou posologie spécifique à la vitamine n’est renseignée.';
  @override
  String get localNamesTitle => 'Noms dans les langues';
  @override
  String get noLocalNames => 'Aucun nom local renseigné.';
  @override
  String get description => 'Description';
  @override
  String get distribution => 'Répartition';
  @override
  String get recognition => 'Reconnaître la plante';
  @override
  String get usefulPart => 'Partie utile';
  @override
  String get contraindications => 'Contre-indications';
  @override
  String get adverseEffects => 'Effets indésirables connus';
  @override
  String get reference => 'Référence bibliographique';
  @override
  String get recipeLoading => 'Chargement de la recette';
  @override
  String get recipeError => 'La recette n’a pas pu être chargée.';
  @override
  String get retryRecipe => 'Réessayer la recette';
  @override
  String get recipeUnavailableTitle => 'Recette indisponible';
  @override
  String get recipeMismatch =>
      'Cette recette ne correspond pas à la plante consultée.';
  @override
  String get recipeTitle => 'Recette';
  @override
  String get plantIndication => 'Indication de la plante';
  @override
  String get preparation => 'Méthode de préparation';
  @override
  String get dosage => 'Posologie';
  @override
  String get dietRules => 'Règles hygiéno-diététiques';
  @override
  String get narrativeTitle => 'L’essentiel à écouter';
  @override
  String get listenFon => 'Écouter en fɔngbè';
  @override
  String get pauseAudio => 'Mettre en pause';
  @override
  String get recipesByDisease => 'Recettes par maladie';
  @override
  String get otherRecipes => 'Autres recettes';
  @override
  String get vitaminRecipesNote =>
      'Ces recettes concernent des maladies et ne constituent pas un mode d’emploi pour la vitamine.';
  @override
  String get noRecipes => 'Aucune recette renseignée pour cette plante.';
  @override
  String get noOtherRecipes =>
      'Aucune autre recette disponible pour cette plante.';
  @override
  String get openRecipe => 'Consulter la recette';

  @override
  String get noPhoto => 'Aucune photo disponible';
  @override
  String get photos => 'Photos';
  @override
  String photoLabel(String? type) => switch (type) {
    'feuille' => 'Feuille de la plante',
    'partie_utile' => 'Partie utile de la plante',
    'gros_plan' => 'Gros plan de la plante',
    _ => 'Photo de la plante',
  };
  @override
  String get photoUnavailable => 'Photo indisponible';
  @override
  String get enlargePhoto => 'Agrandir la photo';
  @override
  String get readMore => 'Lire la suite';
  @override
  String copySection(String title) => 'Copier : $title';
  @override
  String get copied => 'Copié dans le presse-papiers';
  @override
  String get readLess => 'Réduire';
  @override
  String get closePhoto => 'Fermer';
  @override
  String photoPosition(int index, int total) => 'Photo $index sur $total';
  @override
  String get audioUnavailable =>
      'Lecture audio indisponible. Vérifiez votre connexion et réessayez.';
  @override
  String playName(String language) => 'Écouter le nom en $language';
  @override
  String pauseName(String language) => 'Mettre en pause le nom en $language';

  @override
  String get pageNotFound => 'Page introuvable';
  @override
  String get backHome => 'Revenir à l’accueil';
  @override
  String get invalidLinkTitle => 'Lien invalide';
  @override
  String get invalidContentTitle => 'Contenu introuvable';
  @override
  String get invalidContentMessage =>
      'Revenez au catalogue pour choisir un contenu.';

  @override
  String get countryScreenTitle => 'Pays';
  @override
  String get chooseCountryHeading => 'Choisissez un pays';
  @override
  String get chooseCountryIntro =>
      'Les données sont pour l’instant complètes pour le Bénin.';
  @override
  String get countryComingSoon => 'Bientôt disponible pour ce pays';
  @override
  String plantCount(int count) => '$count plante${count == 1 ? '' : 's'}';
  @override
  String get countryPlantsTitle => 'Toutes les plantes';
  @override
  String get countryPlantsIntro =>
      'Voici toutes les plantes disponibles. Vous pouvez aussi chercher par nom.';
  @override
  String get noCountryPlants => 'Aucune plante renseignée pour ce pays.';
  @override
  String get searchHint => 'Rechercher une plante, un nom, une maladie…';
  @override
  String get searchStart =>
      'Tapez le nom d’une plante (français, scientifique ou local) ou d’une maladie.';
  @override
  String get searchDiseasesSection => 'Maladies';
  @override
  String get searchPlantsSection => 'Plantes';
  @override
  String get homeTooltip => 'Accueil';
  @override
  String get otherPlantsForCondition => 'Autres plantes contre la même maladie';
  @override
  String get noOtherPlants => 'Aucune autre plante pour cette maladie.';
  @override
  String get voiceTitle => 'Dire votre préoccupation';
  @override
  String get voicePrompt =>
      'Touchez le micro et dites votre problème ou le nom d’une plante.';
  @override
  String get voiceListening => 'J’écoute… parlez maintenant';
  @override
  String get voiceTapToStop => 'Touchez pour arrêter';
  @override
  String get voiceInputLabel => 'Votre préoccupation';
  @override
  String get voiceSearchAction => 'Chercher';
  @override
  String get voiceProposalsTitle => 'Propositions pour vous';
  @override
  String get voiceNoMatch =>
      'Aucune correspondance trouvée. Essayez un autre mot ou choisissez une rubrique.';
  @override
  String get voiceUnavailable =>
      'Micro indisponible. Vous pouvez saisir votre préoccupation ci-dessous.';
  @override
  String get voiceNotUnderstood =>
      'Je n’ai pas bien entendu. Touchez le micro et réessayez, ou écrivez ci-dessous.';
  @override
  String get voiceFonNotice =>
      'La dictée vocale du téléphone comprend le français et les noms locaux courants ; le fɔngbè complet arrivera avec le serveur vocal.';
  @override
  String get voiceKindEmergency => 'Urgence';
  @override
  String get voiceKindDisease => 'Maladie';
  @override
  String get voiceKindVitamin => 'Vitamine';
  @override
  String get voiceKindPlant => 'Plante';
}

class _CatalogueStringsEn extends CatalogueStrings {
  const _CatalogueStringsEn();

  @override
  String get ttsLocale => 'en-US';
  @override
  String sectionLabel(CatalogueSection section) => switch (section) {
    CatalogueSection.maladies => 'Diseases',
    CatalogueSection.urgences => 'Emergencies',
    CatalogueSection.vitamines => 'Vitamins',
  };

  @override
  String get loading => 'Loading the catalogue';
  @override
  String get slowLoading =>
      'The server is starting up, this can take up to a minute…';
  @override
  String get offlineTitle => 'No internet connection';
  @override
  String get offlineMessage =>
      'No internet connection. Check your connection and try again.';
  @override
  String get unavailableTitle => 'Content unavailable';
  @override
  String get timeoutMessage => 'The connection is taking too long. Try again.';
  @override
  String get notFoundMessage => 'This content is no longer available.';
  @override
  String get unavailableMessage =>
      'The catalogue is temporarily unavailable. Try again in a moment.';
  @override
  String get retry => 'Try again';
  @override
  String resultsCount(int count) => '$count result${count == 1 ? '' : 's'}';
  @override
  String get noSearchResults => 'No results for this search.';
  @override
  String get notProvided => 'Not provided';
  @override
  String get listen => 'Listen';

  @override
  String get chooseCountryTitle => 'Choose your country';
  @override
  String get chooseCountrySubtitle =>
      'See the information available in your area.';
  @override
  String get searchCountry => 'Search for a country';
  @override
  String get noCountries => 'No country available yet.';
  @override
  String get noCountryTitle => 'No country available';
  @override
  String get noCountryMessage =>
      'The catalogue will open as soon as a country is added.';
  @override
  String get noCountryShort => 'No country';
  @override
  String get retryCountries => 'Try loading the countries again';
  @override
  String get changeCountry => 'Change country';
  @override
  String get countryNotSaved =>
      'The country is selected for this session. Your choice could not be saved.';
  @override
  String selectedCountrySemantics(String name) =>
      'Selected country: $name. Change country';

  @override
  String get vitaminsSubtitle =>
      'Choose a vitamin to see the plants that provide it.';
  @override
  String get searchVitamin => 'Search for a vitamin';
  @override
  String get noVitamins => 'No vitamins listed for this country.';
  @override
  String get diseasesSubtitle => 'Choose a disease or a symptom.';
  @override
  String get emergenciesSubtitle =>
      'Choose an emergency to see the related information.';
  @override
  String get searchDisease => 'Search for a disease';
  @override
  String get searchEmergency => 'Search for an emergency';
  @override
  String get noDiseases => 'No diseases listed for this country.';
  @override
  String get noEmergencies => 'No emergencies listed for this country.';

  @override
  String get informationTitle => 'Information';
  @override
  String get informationByCountry => 'Information by country';
  @override
  String get knowFirst => 'Know this first';
  @override
  String get hygieneRules => 'Hygiene rules';
  @override
  String get proposedPlants => 'Suggested plants';
  @override
  String get nonPlantMethods => 'Non-plant methods';
  @override
  String get openMethod => 'Open the method';
  @override
  String get comingSoonTitle => 'Content coming soon';
  @override
  String get comingSoonMessage => 'No plant or method listed yet.';

  @override
  String get plantSourcesTitle => 'Source plants';
  @override
  String get yourCountry => 'Your country';
  @override
  String get plantSourcesSection => 'Plant sources';
  @override
  String get plantSourcesText =>
      'See the plants linked to this vitamin. Each plant sheet helps you recognise it and lists its precautions.';
  @override
  String get noPlantSources => 'No source plant listed for this vitamin.';

  @override
  String get methodTitle => 'Method';
  @override
  String get nonPlantMethod => 'Non-plant method';
  @override
  String get firstAid => 'First aid information';
  @override
  String get instructions => 'Instructions and precautions';
  @override
  String get generalInformation => 'General information';

  @override
  String get searchTitle => 'Search';
  @override
  String get findPlant => 'Find a plant';
  @override
  String get findPlantSubtitle =>
      'Search the catalogue plants by French, scientific or local name.';
  @override
  String get plantNameLabel => 'Plant name';
  @override
  String get noPlants => 'No plants available yet.';

  @override
  String get plantSheet => 'Plant sheet';
  @override
  String get attention => 'Warning';
  @override
  String get vitaminSourceTitle => 'Vitamin source plant';
  @override
  String get vitaminSourceText =>
      'This sheet describes the plant. No preparation or dosage specific to the vitamin is listed.';
  @override
  String get localNamesTitle => 'Names in local languages';
  @override
  String get noLocalNames => 'No local name listed.';
  @override
  String get description => 'Description';
  @override
  String get distribution => 'Distribution';
  @override
  String get recognition => 'How to recognise it';
  @override
  String get usefulPart => 'Part used';
  @override
  String get contraindications => 'Contraindications';
  @override
  String get adverseEffects => 'Known side effects';
  @override
  String get reference => 'Bibliographic reference';
  @override
  String get recipeLoading => 'Loading the recipe';
  @override
  String get recipeError => 'The recipe could not be loaded.';
  @override
  String get retryRecipe => 'Try the recipe again';
  @override
  String get recipeUnavailableTitle => 'Recipe unavailable';
  @override
  String get recipeMismatch => 'This recipe does not match this plant.';
  @override
  String get recipeTitle => 'Recipe';
  @override
  String get plantIndication => 'Plant indication';
  @override
  String get preparation => 'How to prepare';
  @override
  String get dosage => 'Dosage';
  @override
  String get dietRules => 'Hygiene and diet advice';
  @override
  String get narrativeTitle => 'Key points to listen to';
  @override
  String get listenFon => 'Listen in Fon';
  @override
  String get pauseAudio => 'Pause';
  @override
  String get recipesByDisease => 'Recipes by disease';
  @override
  String get otherRecipes => 'Other recipes';
  @override
  String get vitaminRecipesNote =>
      'These recipes are for diseases. They are not instructions for the vitamin.';
  @override
  String get noRecipes => 'No recipe listed for this plant.';
  @override
  String get noOtherRecipes => 'No other recipe available for this plant.';
  @override
  String get openRecipe => 'Open the recipe';

  @override
  String get noPhoto => 'No photo available';
  @override
  String get photos => 'Photos';
  @override
  String photoLabel(String? type) => switch (type) {
    'feuille' => 'Leaf of the plant',
    'partie_utile' => 'Part of the plant used',
    'gros_plan' => 'Close-up of the plant',
    _ => 'Photo of the plant',
  };
  @override
  String get photoUnavailable => 'Photo unavailable';
  @override
  String get enlargePhoto => 'Enlarge photo';
  @override
  String get readMore => 'Read more';
  @override
  String copySection(String title) => 'Copy: $title';
  @override
  String get copied => 'Copied to clipboard';
  @override
  String get readLess => 'Show less';
  @override
  String get closePhoto => 'Close';
  @override
  String photoPosition(int index, int total) => 'Photo $index of $total';
  @override
  String get audioUnavailable =>
      'Audio unavailable. Check your connection and try again.';
  @override
  String playName(String language) => 'Listen to the name in $language';
  @override
  String pauseName(String language) => 'Pause the name in $language';

  @override
  String get pageNotFound => 'Page not found';
  @override
  String get backHome => 'Back to home';
  @override
  String get invalidLinkTitle => 'Invalid link';
  @override
  String get invalidContentTitle => 'Content not found';
  @override
  String get invalidContentMessage =>
      'Go back to the catalogue to choose a content.';

  @override
  String get countryScreenTitle => 'Country';
  @override
  String get chooseCountryHeading => 'Choose a country';
  @override
  String get chooseCountryIntro => 'Data is currently complete for Benin.';
  @override
  String get countryComingSoon => 'Coming soon for this country';
  @override
  String plantCount(int count) => '$count plant${count == 1 ? '' : 's'}';
  @override
  String get countryPlantsTitle => 'All plants';
  @override
  String get countryPlantsIntro =>
      'Here are all available plants. You can also search by name.';
  @override
  String get noCountryPlants => 'No plants recorded for this country yet.';
  @override
  String get searchHint => 'Search a plant, a name, a disease…';
  @override
  String get searchStart =>
      'Type the name of a plant (French, scientific or local) or of a disease.';
  @override
  String get searchDiseasesSection => 'Diseases';
  @override
  String get searchPlantsSection => 'Plants';
  @override
  String get homeTooltip => 'Home';
  @override
  String get otherPlantsForCondition => 'Other plants for the same condition';
  @override
  String get noOtherPlants => 'No other plant for this condition.';
  @override
  String get voiceTitle => 'Speak your concern';
  @override
  String get voicePrompt =>
      'Tap the microphone and state your concern or a plant name.';
  @override
  String get voiceListening => 'Listening… speak now';
  @override
  String get voiceTapToStop => 'Tap to stop';
  @override
  String get voiceInputLabel => 'Your concern';
  @override
  String get voiceSearchAction => 'Find';
  @override
  String get voiceProposalsTitle => 'Suggestions for you';
  @override
  String get voiceNoMatch =>
      'No match found. Try another word or pick a section below.';
  @override
  String get voiceUnavailable =>
      'Microphone unavailable. You can type your concern below.';
  @override
  String get voiceNotUnderstood =>
      'I didn’t catch that. Tap the microphone and try again, or type below.';
  @override
  String get voiceFonNotice =>
      'Phone voice input recognises French and common local names; full Fon voice support will come with the voice server.';
  @override
  String get voiceKindEmergency => 'Emergency';
  @override
  String get voiceKindDisease => 'Disease';
  @override
  String get voiceKindVitamin => 'Vitamin';
  @override
  String get voiceKindPlant => 'Plant';
}

final catalogueStringsProvider = Provider<CatalogueStrings>(
  (ref) => CatalogueStrings.of(ref.watch(currentLanguageProvider)),
);
