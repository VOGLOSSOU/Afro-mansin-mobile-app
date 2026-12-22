enum AppLanguage {
  fr('fr', 'Français', 'Français', 'fr-FR'),
  fon('fon', 'Fɔngbè (Fon)', 'Fɔngbè', null),
  en('en', 'English', 'English', 'en-US');

  const AppLanguage(
    this.code,
    this.displayName,
    this.shortName,
    this.ttsLocale,
  );

  final String code;
  final String displayName;
  final String shortName;
  final String? ttsLocale;

  /// Le TTS natif du téléphone ne gère pas le Fongbe : seuls les vrais
  /// enregistrements audio doivent être joués pour le Fongbe.
  bool get supportsTtsFallback => ttsLocale != null;

  /// Locale de reconnaissance vocale : FR ou EN (le téléphone ne transcrit pas
  /// le fɔngbè, donc repli fr_FR pour noms propres/mots courants).
  String get speechLocale => this == en ? 'en_US' : 'fr_FR';

  static AppLanguage? fromCode(String? code) {
    for (final lang in values) {
      if (lang.code == code) return lang;
    }
    return null;
  }
}

/// Clés d'audios fixes d'interface dans `assets/audio/<lang>/<key>.mp3`.
class AudioAssetKeys {
  AudioAssetKeys._();

  static const welcomeLangs = 'welcome_langs';
  static const langFr = 'lang_fr';
  static const langFon = 'lang_fon';
  static const langEn = 'lang_en';
  static const speakerPrompt = 'speaker_prompt';
  static const safetyPhrase = 'safety_phrase';
  static const homeIntro = 'home_intro';
  static const voicePrompt = 'voice_prompt';
}

class AppStrings {
  const AppStrings({
    required this.chooseLanguageTitle,
    required this.chooseLanguageHint,
    required this.languageIntroVoice,
    required this.languageSpokenName,
    required this.speakerPromptTitle,
    required this.speakerPromptSubtitle,
    required this.speakerPromptVoice,
    required this.speakerYes,
    required this.speakerNo,
    required this.speakerOnTooltip,
    required this.speakerOffTooltip,
    required this.safetyTitle,
    required this.safetyShortHint,
    required this.safetyPhrase,
    required this.listenAgain,
    required this.startAction,
    required this.continueAction,
    required this.skipAction,
    required this.nextAction,
    required this.voiceGuideTitle,
    required this.voiceGuideOn,
    required this.voiceGuideOff,
    required this.onboardWelcomeTitle,
    required this.onboardWelcomeBody,
    required this.onboardJourneyTitle,
    required this.onboardJourneyBody,
    required this.onboardListenTitle,
    required this.onboardListenBody,
    required this.listenLabel,
    required this.searchLabel,
    required this.speakLabel,
    required this.fonDraftNotice,
    required this.homeHeading,
    required this.homeIntroVoice,
    required this.searchPlaceholder,
    required this.voiceSearchTooltip,
    required this.diseaseTitle,
    required this.diseaseSubtitle,
    required this.emergenciesTitle,
    required this.emergenciesSubtitle,
    required this.vitaminsTitle,
    required this.vitaminsSubtitle,
    required this.plantsTitle,
    required this.plantsSubtitle,
    required this.countryTitle,
    required this.countrySubtitle,
    required this.changeLanguage,
    required this.changeCountry,
    required this.shortDisclaimer,
    required this.chooseCountryPrompt,
    required this.beforeUseTitle,
    required this.emergencyNoticeTitle,
    required this.emergencyNoticeText,
    this.contentLanguageNotice,
  });

  final String chooseLanguageTitle;
  final String chooseLanguageHint;
  final String languageIntroVoice;
  final String languageSpokenName;
  final String speakerPromptTitle;
  final String speakerPromptSubtitle;
  final String speakerPromptVoice;
  final String speakerYes;
  final String speakerNo;
  final String speakerOnTooltip;
  final String speakerOffTooltip;
  final String safetyTitle;
  final String safetyShortHint;
  final String safetyPhrase;
  final String listenAgain;
  final String startAction;

  // Écran langue + guidage vocal, et onboarding (parcours de la maquette).
  final String continueAction;
  final String skipAction;
  final String nextAction;
  final String voiceGuideTitle;
  final String voiceGuideOn;
  final String voiceGuideOff;
  final String onboardWelcomeTitle;
  final String onboardWelcomeBody;
  final String onboardJourneyTitle;
  final String onboardJourneyBody;
  final String onboardListenTitle;
  final String onboardListenBody;
  final String listenLabel;
  final String searchLabel;
  final String speakLabel;
  final String fonDraftNotice;
  final String homeHeading;
  final String homeIntroVoice;
  final String searchPlaceholder;
  final String voiceSearchTooltip;
  final String diseaseTitle;
  final String diseaseSubtitle;
  final String emergenciesTitle;
  final String emergenciesSubtitle;
  final String vitaminsTitle;
  final String vitaminsSubtitle;

  /// Accueil de la maquette : Maladie / Plantes / Pays.
  final String plantsTitle;
  final String plantsSubtitle;
  final String countryTitle;
  final String countrySubtitle;
  final String changeLanguage;
  final String changeCountry;
  final String shortDisclaimer;
  final String chooseCountryPrompt;
  final String beforeUseTitle;
  final String emergencyNoticeTitle;
  final String emergencyNoticeText;

  /// Affiché sur les fiches quand le contenu de l'API n'est pas dans la langue choisie.
  final String? contentLanguageNotice;

  static AppStrings of(AppLanguage lang) => switch (lang) {
    AppLanguage.fr => fr,
    AppLanguage.fon => fon,
    AppLanguage.en => en,
  };

  static const fr = AppStrings(
    chooseLanguageTitle: 'Choisissez votre langue',
    chooseLanguageHint: 'Appuyez sur votre langue',
    languageIntroVoice:
        'Bienvenue. Choisissez votre langue : Français, Fongbe, ou Anglais.',
    languageSpokenName: 'Français',
    speakerPromptTitle: 'Écouter les conseils ?',
    speakerPromptSubtitle: 'L’audio vous guide sans avoir à lire.',
    speakerPromptVoice:
        'Voulez-vous activer le haut-parleur pour écouter les conseils ?',
    speakerYes: 'Oui, activer l’audio',
    speakerNo: 'Non, lire seulement',
    speakerOnTooltip: 'Audio activé — appuyer pour couper',
    speakerOffTooltip: 'Audio coupé — appuyer pour activer',
    safetyTitle: 'Avant de commencer',
    safetyShortHint: 'Information santé uniquement — pas une ordonnance.',
    safetyPhrase:
        'Les conseils contenus dans cette application ne représentent aucunement '
        'une consultation médicale et ne peuvent pas se substituer à elle.',
    listenAgain: 'Réécouter',
    startAction: 'Commencer',
    continueAction: 'Continuer',
    skipAction: 'Passer',
    nextAction: 'Suivant',
    voiceGuideTitle: 'Guidage vocal',
    voiceGuideOn: 'Les conseils sont lus à voix haute.',
    voiceGuideOff: 'Lecture seule, sans son.',
    onboardWelcomeTitle: 'Les plantes qui soignent, à portée de main',
    onboardWelcomeBody:
        'Ama rassemble les plantes médicinales d’Afrique : leurs noms dans vos langues, leurs usages et leurs précautions.',
    onboardJourneyTitle: 'Par maladie, par plante ou par pays',
    onboardJourneyBody:
        'Choisissez une maladie pour voir les plantes utilisées, parcourez toutes les plantes de votre pays, ou changez de pays à tout moment.',
    onboardListenTitle: 'Écoutez, cherchez, parlez',
    onboardListenBody:
        'Chaque fiche se lit à voix haute. Cherchez une plante par son nom local, ou dites simplement votre problème au micro.',
    listenLabel: 'Écouter',
    searchLabel: 'Chercher',
    speakLabel: 'Parler',
    fonDraftNotice:
        'Fongbè : textes provisoires en attente de validation par un locuteur natif.',
    homeHeading: 'Que recherchez-vous ?',
    homeIntroVoice:
        'Que voulez-vous faire ? Chercher par maladie, parcourir les plantes, ou changer de pays.',
    searchPlaceholder: 'Rechercher une plante, un nom, une maladie…',
    voiceSearchTooltip: 'Dire votre préoccupation au micro',
    diseaseTitle: 'Maladie',
    diseaseSubtitle: 'Les plantes utilisées selon la maladie ou le symptôme',
    emergenciesTitle: 'Urgences',
    emergenciesSubtitle: "Plantes et gestes en cas d'urgence",
    vitaminsTitle: 'Vitamines',
    vitaminsSubtitle: 'Les plantes riches en vitamines A, B, C, D',
    plantsTitle: 'Plantes',
    plantsSubtitle: 'Toutes les plantes',
    countryTitle: 'Pays',
    countrySubtitle: 'Changer de pays',
    changeLanguage: 'Changer de langue',
    changeCountry: 'Changer de pays',
    shortDisclaimer:
        'Informations à titre indicatif. Ne remplace pas un avis médical.',
    chooseCountryPrompt: 'Choisissez un pays dès que la liste est disponible.',
    beforeUseTitle: 'Avant toute utilisation',
    emergencyNoticeTitle: 'En cas d’urgence',
    emergencyNoticeText:
        'Ces informations ne remplacent pas une prise en charge médicale. '
        'En cas d’urgence, contactez les secours locaux.',
  );

  static const fon = AppStrings(
    chooseLanguageTitle: 'Sɔ́ gbè towe',
    chooseLanguageHint: 'Zǐn gbè towe jí',
    languageIntroVoice: 'Mi nɔ ku. Sɔ́ gbè towe.',
    languageSpokenName: 'Fɔngbè',
    speakerPromptTitle: 'Sè xó lɛ ɖò gbè mɛ à ?',
    speakerPromptSubtitle: 'Gbè-sísè ná xlɛ́ ali we ma xà wě ó.',
    speakerPromptVoice: 'A jló na sè xó lɛ ɖò gbè mɛ à ?',
    speakerYes: 'Ɛɛn, sè xó lɛ',
    speakerNo: 'Eǒ, xà kɛ́ɖɛ́',
    speakerOnTooltip: 'Gbè-sísè ɖò te — zǐn bo sú',
    speakerOffTooltip: 'Gbè-sísè sú — zǐn bo hùn',
    safetyTitle: 'Cobɔ a na jɛ̀ nukɔn',
    safetyShortHint: 'Nùkplɔnkplɔn kɛ́ɖɛ́ — é nyí dotoyiyi ǎ.',
    safetyPhrase:
        'Nùɖɔɖò e ɖò wěmɛ elɔ mɛ ɔ nyí dotoyiyi ǎ, '
        'é sixu ɖó dotoyiyi tɛn mɛ ǎ.',
    listenAgain: 'Sè xó ɔ́ lɛ́',
    startAction: 'Jɛ̀ nukɔn',
    // Textes de l'onboarding pas encore traduits en fɔngbè : français en
    // attendant une traduction validée (jamais de traduction inventée).
    continueAction: 'Continuer',
    skipAction: 'Passer',
    nextAction: 'Suivant',
    voiceGuideTitle: 'Guidage vocal',
    voiceGuideOn: 'Les conseils sont lus à voix haute.',
    voiceGuideOff: 'Lecture seule, sans son.',
    onboardWelcomeTitle: 'Les plantes qui soignent, à portée de main',
    onboardWelcomeBody:
        'Ama rassemble les plantes médicinales d’Afrique : leurs noms dans vos langues, leurs usages et leurs précautions.',
    onboardJourneyTitle: 'Par maladie, par plante ou par pays',
    onboardJourneyBody:
        'Choisissez une maladie pour voir les plantes utilisées, parcourez toutes les plantes de votre pays, ou changez de pays à tout moment.',
    onboardListenTitle: 'Écoutez, cherchez, parlez',
    onboardListenBody:
        'Chaque fiche se lit à voix haute. Cherchez une plante par son nom local, ou dites simplement votre problème au micro.',
    listenLabel: 'Écouter',
    searchLabel: 'Chercher',
    speakLabel: 'Parler',
    fonDraftNotice:
        'Fɔngbè : brouillon e è ɖó na kpɔ́n xá mɛ e nɔ ɖɔ fɔngbè ganji é.',
    homeHeading: 'Etɛ a jló na dín ?',
    homeIntroVoice: 'Sɔ́ Azɔn, Alɔgɔ̌nɔ-xó, alǒ Vitamines.',
    searchPlaceholder: 'Dín',
    voiceSearchTooltip: 'Ɖɔ nǔ e ɖò tɛn we é ɖò mǐklo mɛ',
    diseaseTitle: 'Azɔn',
    diseaseSubtitle: 'Atín e è nɔ zán dó gbɔ azɔn lɛ',
    emergenciesTitle: 'Urgences',
    emergenciesSubtitle: 'Atín kpó alɔgɔ̌ kpó ɖò xó syɛnsyɛn mɛ',
    vitaminsTitle: 'Vitamines',
    vitaminsSubtitle: 'Atín e ɖó vitamines A, B, C, D lɛ',
    // Libellés de la maquette pas encore traduits en fɔngbè : français en
    // attendant une traduction validée (jamais de traduction inventée).
    plantsTitle: 'Plantes',
    plantsSubtitle: 'Toutes les plantes',
    countryTitle: 'Pays',
    countrySubtitle: 'Changer de pays',
    changeLanguage: 'Ɖyɔ gbè',
    changeCountry: 'Ɖyɔ tò',
    shortDisclaimer: 'Nùkplɔnkplɔn kɛ́ɖɛ́ wɛ. É ɖó dotoyiyi tɛn mɛ ǎ.',
    chooseCountryPrompt: 'Sɔ́ tò ɖé hwenu e wěmɛ ɔ́ ná tɔ́n é.',
    // Avertissements médicaux : français tant qu'une traduction validée manque.
    beforeUseTitle: 'Avant toute utilisation',
    emergencyNoticeTitle: 'En cas d’urgence',
    emergencyNoticeText:
        'Ces informations ne remplacent pas une prise en charge médicale. '
        'En cas d’urgence, contactez les secours locaux.',
    contentLanguageNotice:
        'Les fiches des plantes sont en français pour le moment.',
  );

  static const en = AppStrings(
    chooseLanguageTitle: 'Choose your language',
    chooseLanguageHint: 'Tap your language',
    languageIntroVoice:
        'Welcome. Choose your language: French, Fongbe, or English.',
    languageSpokenName: 'English',
    speakerPromptTitle: 'Listen to guidance?',
    speakerPromptSubtitle: 'Audio guides you without having to read.',
    speakerPromptVoice:
        'Would you like to turn on audio to listen to guidance?',
    speakerYes: 'Yes, turn audio on',
    speakerNo: 'No, read only',
    speakerOnTooltip: 'Audio on — tap to mute',
    speakerOffTooltip: 'Audio muted — tap to turn on',
    safetyTitle: 'Before you start',
    safetyShortHint: 'Health information only — not a prescription.',
    safetyPhrase:
        'The advice in this app is not a medical consultation '
        'and cannot replace one.',
    listenAgain: 'Listen again',
    startAction: 'Start',
    continueAction: 'Continue',
    skipAction: 'Skip',
    nextAction: 'Next',
    voiceGuideTitle: 'Voice guidance',
    voiceGuideOn: 'Advice is read aloud.',
    voiceGuideOff: 'Reading only, no sound.',
    onboardWelcomeTitle: 'Healing plants, within reach',
    onboardWelcomeBody:
        'Ama gathers the medicinal plants of Africa: their names in your languages, their uses and their precautions.',
    onboardJourneyTitle: 'By disease, by plant or by country',
    onboardJourneyBody:
        'Choose a disease to see the plants used, browse all the plants of your country, or change country at any time.',
    onboardListenTitle: 'Listen, search, speak',
    onboardListenBody:
        'Every sheet can be read aloud. Search a plant by its local name, or simply say your concern into the microphone.',
    listenLabel: 'Listen',
    searchLabel: 'Search',
    speakLabel: 'Speak',
    fonDraftNotice: 'Fon: draft wording pending review by a native speaker.',
    homeHeading: 'What are you looking for?',
    homeIntroVoice:
        'What would you like to do? Search by disease, browse plants, or change country.',
    searchPlaceholder: 'Search a plant, a name, a disease…',
    voiceSearchTooltip: 'Speak your concern',
    diseaseTitle: 'Disease',
    diseaseSubtitle: 'Plants used by disease or symptom',
    emergenciesTitle: 'Emergencies',
    emergenciesSubtitle: 'Plants and first aid in emergencies',
    vitaminsTitle: 'Vitamins',
    vitaminsSubtitle: 'Plants rich in vitamins A, B, C, D',
    plantsTitle: 'Plants',
    plantsSubtitle: 'All plants',
    countryTitle: 'Country',
    countrySubtitle: 'Change country',
    changeLanguage: 'Change language',
    changeCountry: 'Change country',
    shortDisclaimer: 'For information only. Does not replace medical advice.',
    chooseCountryPrompt: 'Choose a country as soon as the list loads.',
    beforeUseTitle: 'Before any use',
    emergencyNoticeTitle: 'In an emergency',
    emergencyNoticeText:
        'This information does not replace medical care. '
        'In an emergency, call your local emergency services.',
    contentLanguageNotice:
        'Plant information is currently available in French only.',
  );
}
