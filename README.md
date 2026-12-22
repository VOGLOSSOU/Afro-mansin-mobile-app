# Ama - application mobile

Application mobile Flutter (Android + iOS) de **plantes médicinales africaines**, pensée pour
être utilisable sans savoir bien lire. Au premier lancement, l'utilisateur choisit sa langue
(français, fɔngbè ou anglais) et le guidage vocal sur le même écran, puis découvre l'app en 4
pages. L'accueil propose **Maladie / Plantes / Pays**, une recherche (noms français,
scientifiques et locaux, maladies) et un micro. La fiche d'une plante donne ses noms en langues
locales, un narratif lu à voix haute, ses photos avec crédit, la recette, la posologie et les
précautions. Le suivi post-utilisation à 48 h reste reporté.

**Documentation complète du projet**, lisible en ligne (un lien suffit) :
`https://afro-mansin-api.onrender.com/guides`. Présentation sans jargon :
[docs_api/comment-fonctionne-ama.txt](docs_api/comment-fonctionne-ama.txt).

> Ce dépôt contient **uniquement l'app mobile**. L'API (NestJS) et le panel d'administration (React)
> sont dans leurs propres dépôts. L'app ne fait que lire l'API, sans compte.

Projet anciennement nommé **Afro Mansìn**. Le client a abandonné ce nom, le nouveau nom est **Ama**
(« feuille » en fon). Voir [Nom et identifiants](#nom-et-identifiants) : les identifiants
techniques portent encore l'ancien nom.

---

## État d'avancement

| Élément | État |
|---|---|
| Splash animé ~6 s (ondes depuis le logo, slogan, langues, barre de progression ocre) | ✅ |
| Typographie Fraunces + Noto Sans (embarquées) | ✅ |
| Choix de la langue au premier lancement (FR / Fɔngbè / EN) | ✅ modifiable depuis le header |
| Langue et guidage vocal sur le même écran (voix activée par défaut, interrupteur) | ✅ bouton haut-parleur permanent dans le header ensuite |
| Onboarding de première ouverture, 4 pages lues à voix haute : bienvenue, Maladie / Plantes / Pays, écouter / chercher / parler, phrase de sécurité | ✅ images `assets/images/onboarding_1..3.jpg` (originaux PNG dans `design/onboarding/`) |
| Interface traduite (accueil, onboarding, catalogue) | ✅ FR et EN ; fɔngbè partiel, voir [Langues et audio](#langues-et-audio) |
| Guidage audio (consignes lues, bouton 🔊 sur les noms et les sections) | ✅ voix du téléphone en FR/EN ; mp3 fɔngbè à fournir |
| Thème et charte graphique | ✅ |
| Parcours de la maquette « retours client » : accueil Maladie / Plantes / Pays, écran Pays (pays sans données grisés), plantes du pays, recherche plantes + noms locaux + maladies sur tous les écrans, 🏠, fiche plante dans l'ordre de la maquette | ✅ |
| Entrée vocale (micro → orientation directe ou propositions) | ✅ dictée FR/EN + saisie de secours ; fɔngbè complet à prévoir côté serveur |
| Narratif de la recette (FR lu à voix haute, fɔngbè avec enregistrement) | ✅ 183 narratifs FR en base de test ; enregistrements fɔngbè à fournir |
| Pays mémorisé → maladie (urgences en rouge) ou plantes du pays → fiche plante avec recette | ✅ GET publics sur l’API (Render) |
| Noms locaux, photos (avec crédit, version allégée) et audio | ✅ champs absents gérés ; HTTPS uniquement |
| Suivi à 48 h (notification locale + questionnaire) | Reporté |
| Icône de l'app « Ama » et nom sous l'icône | ✅ générée depuis `design/logo/1-icone-app.png` (version vectorielle souhaitée, voir [Logo](#logo)) |

---

## Démarrer

Prérequis : Flutter 3.41+ (Dart 3.11+), Android SDK et/ou Xcode.

```bash
flutter pub get
flutter run
```

Pour revoir le premier lancement (langue, audio, onboarding), désinstaller l'app ou effacer ses
données.

### API et parcours intégrés

La base par défaut est `https://afro-mansin-api.onrender.com`, sans préfixe `/api` et sans token. Pour viser un autre environnement :

```bash
flutter run --dart-define=API_BASE_URL=https://votre-api.example.com
```

Les IDs viennent des réponses de l’API, jamais de constantes de production dans le code de l’application. La liste Maladie charge toutes les maladies du pays (urgences comprises, en rouge). La recette et la fiche plante sont chargées séparément. Délais réseau : 30 s pour se connecter, 75 s pour la réponse (réveil du serveur de test), avec un message après 6 s.

Les nouvelles pages proposent recherche locale dans les listes, états vides, chargement, erreur réseau et reprise, ainsi que rafraîchissement par glissement. Les détails sont conservés en mémoire pour la session, sans cache disque du catalogue. Les noms dans les langues sont en Noto Sans, les noms scientifiques en italique. Aucun média n’est inventé quand les URL sont absentes.

Catalogue de test (22/12/2026) : Bénin (75 plantes, 71 maladies) et Sénégal (6 plantes), 183 recettes avec narratifs, 10 photos. Voir [le parcours illustré](docs_api/parcours-user-illustre.md) et [la note d’intégration mobile](docs_api/integration-mobile.md).

### Vérifications avant commit / release

```bash
flutter analyze   # doit être à 0 issue
flutter test
```

La checklist de release complète est dans
[FLUTTER_ARCHITECTURE_GUIDE.md §10](FLUTTER_ARCHITECTURE_GUIDE.md#10-checklist-avant-chaque-release).

---

## Architecture

**Le guide [FLUTTER_ARCHITECTURE_GUIDE.md](FLUTTER_ARCHITECTURE_GUIDE.md) est la référence
obligatoire** pour tout le code de ce projet. En résumé :

- Organisation par feature : `features/<feature>/{data, domain, presentation}`, avec `core/`
  pour le transverse et `app/` pour le router et le thème.
- Riverpod 2, avec deux patterns seulement : `FutureProvider.family` + `keepAlive` pour une page
  détail, `StateNotifier` pour une liste ou un flux complexe. Riverpod reste volontairement en
  2.x, parce que `StateNotifier` n'est plus qu'en « legacy » dans Riverpod 3.
- go_router : seuls les onglets de la bottom nav vont dans le `ShellRoute`. Toutes les pages de
  détail sont en routes top-level.
- Pas de code-gen : le parsing JSON → entités est écrit à la main dans la couche `data`.
- `main()` appelle `runApp()` immédiatement, sans aucun `await` avant le premier rendu.
- On n'ajoute une dépendance ou un composant partagé que quand le besoin est concret.

### Connexion internet requise

Décision du 17/10/2026 : **pour l'instant, l'app fonctionne uniquement en ligne**. Le mode
hors-ligne sera ajouté une fois l'app stable. En attendant :

- pas de cache persistant des données de l'API (textes, photos, audios). Le cache
  « stale-while-error » du guide (§5) est donc mis de côté pour l'instant ;
- seul un cache en mémoire pour la durée de la session est autorisé (Riverpod `keepAlive`), pour
  éviter de recharger un écran déjà visité ;
- chaque écran qui appelle l'API affiche un état clair « Pas de connexion internet » avec un
  bouton **Réessayer** ;
- tout accès aux données passe par les repositories (couche `data`). Le mode hors-ligne pourra
  ainsi y être ajouté plus tard sans toucher aux écrans.

### Arborescence actuelle

```
lib/
├── main.dart                       # runApp immédiat + MaterialApp.router
├── app/
│   ├── router/app_router.dart      # Splash, langue (+ guidage vocal), onboarding, accueil, catalogue
│   └── theme/                      # app_colors, app_spacing, app_typography, app_theme
├── core/
│   ├── api/public_api.dart         # GET Dio publics, timeouts et erreurs
│   ├── audio/                      # Service audio (mp3 puis voix du téléphone) + widgets 🔊
│   ├── i18n/app_strings.dart       # Langues et textes d'accueil / onboarding / avertissements
│   ├── utils/app_info.dart         # Nom de l'app, slogan, avertissement médical
│   └── widgets/                    # medical_disclaimer (bas de chaque écran)
└── features/
    ├── splash/                     # Splash animé → première étape non faite, ou accueil
    ├── preferences/                # Langue, audio, onboarding vu (shared_preferences)
    ├── onboarding/                 # 4 pages : le parcours de l'app, puis la phrase de sécurité
    ├── home/                       # Accueil : Maladie / Plantes / Pays, recherche et micro
    └── catalogue/                  # Entités, repository, providers, listes, fiches, textes FR/EN
```

### Dépendances

| Package | Rôle |
|---|---|
| `flutter_riverpod` ^2.6 | State management |
| `go_router` | Navigation |
| `shared_preferences` | Préférences locales : langue, audio, onboarding vu, pays (identifiants seulement) |
| `dio` | GET publics de l’API, timeouts et gestion des erreurs |
| `just_audio` | Lecture des mp3 d'interface et des noms locaux quand audio_url est renseigné |
| `flutter_tts` | Voix du téléphone en français et en anglais quand aucun mp3 n'existe |
| `speech_to_text` | Reconnaissance vocale pour l'entrée « dire votre préoccupation » (FR/EN) |
| `flutter_native_splash` (dev) | Génération du splash natif |

Les polices ne passent pas par `google_fonts` : elles sont déclarées dans `pubspec.yaml`.

### Langues et audio

Suite aux retours sur la première présentation, l'app guide l'utilisateur à la voix.

**Premier lancement** : splash animé (~6 s) → choix de la langue et du guidage vocal sur le même
écran → onboarding (4 pages, la dernière avec la phrase de sécurité) → accueil. Le splash reprend à la première étape non faite. Tant que les préférences ne
sont pas chargées, l'app reste muette.

**Textes**

- Accueil, onboarding et avertissements : [lib/core/i18n/app_strings.dart](lib/core/i18n/app_strings.dart).
- Catalogue : [catalogue_strings.dart](lib/features/catalogue/presentation/catalogue_strings.dart),
  en français et en anglais.
- **Fɔngbè** : l'accueil et l'onboarding ont un brouillon à faire valider par un locuteur natif.
  Le catalogue et les avertissements médicaux restent en français en fɔngbè : on ne traduit pas
  « Contre-indications » ou « Posologie » sans validation.
- Le **contenu de l'API** (fiches, recettes) n'existe qu'en français. En anglais et en fɔngbè,
  une note le signale sur les fiches.

**Audio** ([lib/core/audio/](lib/core/audio/))

1. Un mp3 enregistré dans `assets/audio/<langue>/` est toujours lu en priorité.
2. Sinon, la voix du téléphone prend le relais, en français et en anglais seulement. Jamais en
   fɔngbè : la prononciation serait incompréhensible.
3. À l'ouverture d'une liste, sa consigne est lue si l'audio est activé.
4. Chaque tuile, le nom de la plante et chaque section de fiche ont un bouton 🔊. Il marche même
   audio coupé, puisque c'est un geste volontaire. Le contenu est lu avec la voix française.
5. Une recette peut avoir un **narratif** (champs `narratif_*` de l'API) : un texte continu qui
   résume la fiche. En français, il est lu automatiquement à l'ouverture. En fɔngbè, le texte fon
   s'affiche et s'écoute seulement via son enregistrement (`narratif_fon_audio_url`). En anglais,
   le texte français s'affiche et se lit à la demande.

La liste des mp3 à enregistrer est dans [assets/audio/README.md](assets/audio/README.md).

Sur Android 11+, `flutter_tts` a besoin de la déclaration `TTS_SERVICE` dans `<queries>` du
`AndroidManifest.xml` (déjà en place). À vérifier sur un vrai téléphone : les tests ne passent
pas par le moteur de synthèse.

---

## Charte graphique

Palette « terre et plantes », définie dans [lib/app/theme/app_colors.dart](lib/app/theme/app_colors.dart) :

| Rôle | Couleur | Hex |
|---|---|---|
| Primaire | Vert forêt | `#2E6B3F` |
| Secondaire | Terracotta | `#B5582A` |
| Accent (audio, badges) | Ocre | `#D9A441` |
| Fond | Crème | `#FAF6EE` |
| Texte | Brun très foncé | `#2B2118` |
| Urgences / mises en garde | Rouge | `#B3261E` |

**Le rouge est réservé** aux urgences (signalées dans la liste Maladie) et aux mises en garde (contre-indications,
« Attention »). Ne pas l'utiliser ailleurs, pour qu'il garde son poids.

L'avertissement médical (« Les conseils contenus dans cette application ne représentent
aucunement une consultation médicale… ») est centralisé dans `AppInfo.medicalDisclaimer`. La
maquette l'affiche sur tous les écrans.

### Typographie

Deux polices, **embarquées dans l'app** (`assets/fonts/`, licence OFL, aucun téléchargement à
l'exécution) et centralisées dans [lib/app/theme/app_typography.dart](lib/app/theme/app_typography.dart) :

- **Fraunces** : uniquement les titres et les noms de plantes en gros. Jamais pour du texte
  courant ni des boutons.
- **Noto Sans** : tout le reste (textes, boutons, menus, champs, légendes).

Règles :

- **Noms en langues locales (fon, yoruba, goun…) toujours en Noto Sans**, même dans un titre.
  Fraunces n'a pas les lettres ɛ ɔ ɖ Ɖ Ɔ ǹ (vérifié) : elles basculent en Noto Sans via le
  repli (`fontFamilyFallback`), et le mot devient visuellement mélangé.
- **Noms scientifiques toujours en italique** : utiliser `AppTypography.scientificName`.
- Jamais de `fontFamily` ni de taille en dur dans un widget : partir de
  `Theme.of(context).textTheme.xxx` (éventuellement `.copyWith(color: …)`).

| Usage | Style du thème | Police | Taille / graisse |
|---|---|---|---|
| Titre écran / nom de plante (fiche) | `headlineLarge` | Fraunces | 28 / 600 |
| Titre de section | `headlineMedium` | Fraunces | 22 / 600 |
| Nom de plante dans une carte | `titleMedium` | Fraunces | 18 / 500 |
| Texte courant | `bodyLarge` | Noto Sans | 16 / 400 |
| Texte secondaire | `bodyMedium` | Noto Sans | 14 / 400 |
| Boutons, onglets, labels | `labelLarge` | Noto Sans | 14 / 500 |
| Légendes, badges | `labelSmall` | Noto Sans | 12 / 500 |

Les fichiers `.ttf` statiques ont été générés depuis les polices variables de Google Fonts
(Fraunces : opsz 24, SOFT 0, WONK 0 ; Noto Sans : wdth 100).

Phrase de contrôle des caractères : `Amavivɛ ɖɔ Ɖɛ Ɔ ẹ ọ ṣ ǹ ɛ̀ ɔ́ - Vernonia amygdalina`.

### Logo

- `ama-logos.png` : image source générée (3 déclinaisons du même logo sur une seule image).
- `assets/images/` : versions à fond transparent **utilisées par l'app** :
  - `logo_symbol.png` : symbole couleur ;
  - `logo_symbol_light.png` : symbole crème, pour les fonds verts ;
  - `logo_full.png` : symbole + « Ama » ;
  - `logo_full_light.png` : symbole + « Ama » en crème, pour les fonds verts (utilisé par le splash).
- `design/logo/` : déclinaisons pour la communication (non embarquées dans l'app), dont les
  versions sur fond vert en 1024 × 1024.

- `assets/launcher/` : images sources de l'**icône de l'app** (feuille sur fond crème, tirée de
  `design/logo/1-icone-app.png`), générées en toutes tailles Android/iOS par
  `dart run flutter_launcher_icons` (configuration en bas du `pubspec.yaml`).

⚠️ La source ne fait qu'environ 280 × 370 px par logo : l'icône est agrandie. Le rendu est propre
à taille d'icône, mais une version vectorisée (SVG) du symbole est souhaitée pour l'App Store et
l'impression. Après régénération des icônes, vérifier que `ios/Runner.xcodeproj/project.pbxproj`
n'a pas été modifié par erreur (défaut connu de l'outil).

### Splash natif

Configuré dans la section `flutter_native_splash` du `pubspec.yaml` : fond vert uni, pour
s'enchaîner sans flash avec le splash Flutter. Après toute modification de cette section :

```bash
dart run flutter_native_splash:create
```

---

## Nom et identifiants

Le nom et le package sont **provisoires**. Ils restent modifiables jusqu'à la première
publication sur les stores ; après, l'identifiant du package devient définitif.

| Élément | Valeur actuelle | Où le changer |
|---|---|---|
| Nom affiché dans l'app | `Ama` | `AppInfo.name` dans [lib/core/utils/app_info.dart](lib/core/utils/app_info.dart) |
| Nom sous l'icône Android | `Ama` | `android:label` dans `android/app/src/main/AndroidManifest.xml` |
| Nom sous l'icône iOS | `Ama` (aussi `CFBundleName`) | `CFBundleDisplayName` dans `ios/Runner/Info.plist` |
| Package Android | `com.afromansin.afro_mansin` | `namespace` + `applicationId` dans `android/app/build.gradle.kts`, et déplacer le dossier Kotlin de `MainActivity` |
| Bundle ID iOS | `com.afromansin.afroMansin` | `PRODUCT_BUNDLE_IDENTIFIER` dans `ios/Runner.xcodeproj/project.pbxproj` |
| Nom du package Dart | `afro_mansin` | `name` dans `pubspec.yaml` + imports `package:afro_mansin/` des tests |

Cible envisagée : `com.<domaine-du-client>.app`, à caler sur le nom de domaine retenu.

---

## Documents de référence

| Fichier | Contenu |
|---|---|
| `afro-mansin-05042026-Vf pdf.pdf` | Maquette fonctionnelle du client (31 écrans, parcours complets) |
| `ECHANTILLON_BASE APP EXCEL.xlsx` | Échantillon de données réelles (3 fiches plantes, constipation) |
| [modele-donnees.md](modele-donnees.md) | Modèle de données déduit des deux sources ci-dessus. Côté app, il donne la forme attendue des entités `domain/`, pas un schéma à implémenter |
| [FLUTTER_ARCHITECTURE_GUIDE.md](FLUTTER_ARCHITECTURE_GUIDE.md) | Règles d'architecture à respecter |
| `design/prototype/prototype-retours-client.html` | Maquette « retours client » : **référence du parcours actuel** (accueil Maladie / Plantes / Pays, fiche plante) et source du catalogue importé (183 lignes) |
| [docs_api/](docs_api/) | Copies de la doc du backend (présentation, parcours, guide API client) et note d'intégration mobile ; version à jour en ligne sur `/guides` |

## Points ouverts

- **Catalogue** : contrat disponible dans [docs_api/api-client.md](docs_api/api-client.md) et intégré. Les appels mobiles sont publics, sans compte ni token admin.
- **Hors-ligne** : reporté. Voir [Connexion internet requise](#connexion-internet-requise).
- **Notifications et suivi** : reportés ; aucune permission ni promesse de rappel dans l’onboarding actuel.
- **Fɔngbè** : relecture des textes existants et traduction du catalogue par un locuteur natif ;
  enregistrement des 8 mp3 listés dans [assets/audio/README.md](assets/audio/README.md).
- **Narratif des recettes** : 183 narratifs français importés ; brouillons fɔngbè à faire valider
  et enregistrements fɔngbè à ajouter dans l'admin.
- **Accueil** : aligné sur la maquette (« Maladie / Plantes / Pays ») le 22/12/2026. Les urgences
  sont dans la liste Maladie ; la rubrique Vitamines n'a plus d'entrée sur l'accueil (lien et
  recherche vocale seulement).
- **Logo haute résolution** : l'icône actuelle (22/12/2026) est générée depuis
  `design/logo/1-icone-app.png` (feuille ≈ 360 px, agrandie). Une version vectorielle (SVG) du
  symbole donnera une icône parfaitement nette : la déposer dans `assets/launcher/icon.png`
  (1024 × 1024) puis lancer `dart run flutter_launcher_icons`.
- **Nom définitif et identifiants** : à valider par le client avant publication (disponibilité
  stores, domaine, marque OAPI).
