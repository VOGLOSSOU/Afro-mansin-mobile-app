# Ama - Intégration du catalogue public

Mise à jour : 9 décembre 2026 (langues et guidage audio après les retours client).

## Navigation

- Accueil > Maladie > maladie > plante > fiche et recette sélectionnée.
- Accueil > Urgences > urgence > plante ou méthode non végétale selon les associations.
- Accueil > Vitamines > vitamine > plante source > fiche sans recette vitaminique inventée.
- Recherche d’accueil > recherche locale parmi les plantes par nom français, scientifique ou local > fiche ; recettes par maladie accessibles séparément.
- Autres recettes : exclusion de la recette courante et conservation du pays quand un contexte pays est fourni.

Le pays global est sélectionnable dans le header de l’accueil et des listes. Le Bénin est choisi par son nom dans les données de l’API, sans ID codé en dur. Le choix est mémorisé avec SharedPreferences (identifiant uniquement). Un pays mémorisé absent de la réponse est remplacé par le Bénin, ou le premier pays disponible. Une réponse sans pays affiche un état vide. Un changement sur une liste recharge la rubrique pour le nouveau pays et réinitialise sa recherche. Les fiches déjà ouvertes conservent leur contexte pays et ne proposent pas de changement. La recherche globale de plantes reste indépendante du pays.

Les routes principales sont /catalogue/maladies, /catalogue/urgences et /catalogue/vitamines. Les anciennes routes avec pays explicite restent compatibles.

## Langue et audio dans le catalogue

- Les textes d’interface du catalogue suivent la langue choisie (français ou anglais) via `catalogueStringsProvider`. En fɔngbè, ils restent en français tant qu’une traduction validée manque.
- Les données de l’API ne sont pas traduites. En anglais et en fɔngbè, les fiches maladie, vitamine, méthode et plante affichent une note qui le signale.
- Les messages d’erreur ne reprennent plus le texte de `ApiFailure` : ils sont choisis selon le type d’erreur (hors ligne, délai dépassé, 404, autre) dans la langue de l’utilisateur.
- À l’ouverture d’une liste, sa consigne est lue si l’audio est activé. La lecture s’arrête quand on quitte l’écran.
- Un bouton 🔊 lit le nom d’une tuile, le nom de la plante et chaque section de fiche, avec la voix française du téléphone puisque le contenu est en français.
- Le narratif d’une recette (`narratif_francais`, `narratif_fon`, `narratif_fon_audio_url` sur `GET /indications/:id`, ajoutés le 10 décembre 2026) s’affiche en tête de la recette. En français il est lu automatiquement si l’audio est activé ; en fɔngbè seul l’enregistrement est joué, jamais la synthèse vocale ; en anglais le texte français est lu à la demande. Un serveur sans ces champs n’affiche simplement pas la section.

## Filtre des maladies ordinaires

Le backend accepte `est_urgence=false` depuis le correctif du 10 décembre 2026. L’app continue pourtant de charger `GET /maladies?id_contree=…` sans ce paramètre puis de filtrer en mémoire : un serveur non encore déployé renverrait les urgences pour `false`, et le filtre local donne le bon résultat dans les deux cas. On pourra envoyer `est_urgence=false` une fois le déploiement confirmé.

## Organisation du code

| Emplacement | Rôle |
|---|---|
| lib/core/api/public_api.dart | Client GET Dio, URL par environnement, délais et erreurs accessibles |
| lib/features/catalogue/domain/ | Entités Dart sans parsing JSON ni dépendance Flutter |
| lib/features/catalogue/data/ | Requêtes et parsing manuel des sorties de l’API |
| lib/features/catalogue/presentation/catalogue_strings.dart | Textes d’interface du catalogue en français et en anglais, messages d’erreur |
| lib/core/audio/ | Service audio (mp3 puis voix du téléphone), narration des écrans, boutons 🔊 |
| lib/features/catalogue/presentation/controllers/ | Listes StateNotifier, détails FutureProvider avec cache mémoire de session |
| lib/features/catalogue/presentation/screens/ | Pays, listes, maladie, vitamine, méthode, recherche et fiche plante |
| lib/features/catalogue/presentation/widgets/ | États asynchrones, cartes, textes, galerie et audio |
| lib/app/router/app_router.dart | Pages de catalogue en routes top-level, paramètres validés |

## Contrat pris en compte

Les listes sont des tableaux sans enveloppe ni pagination. Les relations du GET liste ne remplacent pas la source détaillée de la fiche. Les propriétés nulles sont omises à l’écran ou signalées comme non renseignées, sans signifier absence de risque. Les noms peuvent contenir plusieurs variantes séparées par des retours à la ligne.

Les maladies ordinaires sont filtrées en mémoire sans envoyer est_urgence=false. Les urgences envoient est_urgence=true. Aucune route admin ni suivi n’est appelée. Le guide générique d’architecture propose des fonctions d’auth et cache disque qui ne sont pas nécessaires dans le périmètre actuel : elles n’ont pas été ajoutées.

La recherche reste locale et aucun paramètre search n’est envoyé. Les médias sont chargés depuis leurs URL HTTPS lorsqu’elles existent. Les images utilisent le cache mémoire Flutter ; aucun cache persistant de catalogue ou de média n’est ajouté. L’audio utilise just_audio et est libéré à la sortie de la fiche. Les photos et audios de production étant actuellement absents, la lecture de médias réels devra être vérifiée lorsqu’ils seront renseignés.

## Vérification

```bash
flutter analyze
flutter test
flutter build appbundle --debug
```

Les tests automatisés utilisent des réponses publiques enregistrées dans test/fixtures/catalogue.json et un adaptateur Dio de test. Ils ne créent ni ne suppriment de données en production. Ils couvrent les trois parcours, l’absence de recette automatique pour les vitamines, les noms locaux et champs nulls, le filtre urgences, les erreurs et la reprise, les listes vides et la recherche locale.

Les éléments suivants restent hors périmètre : suivi à 48 h, notifications, mode hors ligne et espace admin mobile. La configuration de signature pour une publication sur les stores reste celle du projet et nécessite un travail de release séparé.

## Résultat de la validation dans cet environnement

Validation du 9 décembre 2026 :

- flutter analyze : aucune issue.
- flutter test : 33 tests réussis. En plus des parcours, de la reprise réseau, des liens invalides, du pays mémorisé et du petit écran avec texte agrandi : premier lancement langue → audio → sécurité, catalogue en anglais, catalogue en fɔngbè avec la note de langue, narration muette quand l’audio est coupé, boutons 🔊, service audio et narratif (lecture auto en français, enregistrement seul en fɔngbè, lecture à la demande en anglais).
- Non vérifié ici : la voix du téléphone sur un vrai appareil (Android 11+ et iOS), la lecture d’un média réel de l’API et la compilation native. Aucun appareil n’était connecté.
