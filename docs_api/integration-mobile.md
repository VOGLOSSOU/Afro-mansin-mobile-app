# Ama - Intégration du catalogue public dans l'app mobile

Mise à jour : 22 décembre 2026 (parcours de la maquette « retours client », démarrage refait,
photos avec crédit). Le parcours écran par écran est décrit dans
[parcours-user-illustre.md](parcours-user-illustre.md) ; il est aussi lisible en ligne sur
`https://afro-mansin-api.onrender.com/guides/parcours`.

## Navigation

- Démarrage : splash (~6 s) → langue + guidage vocal (un écran) → onboarding 4 pages (première
  ouverture) → accueil.
- Accueil : barre de recherche + micro, et trois entrées **Maladie / Plantes / Pays**.
- Maladie → toutes les maladies du pays (urgences en rouge) → écran maladie → fiche plante avec la
  recette choisie.
- Plantes → toutes les plantes ayant une recette dans le pays → fiche avec une recette du pays.
- Pays → liste de la maquette + pays de l'API ; pays sans recette grisés (« bientôt »).
- Recherche → maladies du pays et plantes (noms français, scientifiques, locaux) → écran maladie ou
  fiche.
- Micro → dictée FR/EN → ouverture directe si la réponse est claire, propositions sinon.
- Sur chaque écran du catalogue : 🏠 (accueil), 🔊/🔇, barre de recherche.

Routes principales : `/catalogue/maladies`, `/catalogue/plantes-du-pays`, `/catalogue/pays`,
`/catalogue/recherche`, `/catalogue/ecoute`, `/catalogue/maladies/:id`, `/catalogue/plantes/:id`
(`?recette=…&paysId=…`). `/catalogue/urgences` et `/catalogue/vitamines` existent toujours (liens
directs, micro) mais n'ont plus d'entrée sur l'accueil.

Le pays est mémorisé avec SharedPreferences (identifiant seulement). Un pays mémorisé absent de
l'API est remplacé par le Bénin (par son nom), sinon par le premier pays.

## Appels à l'API

| Écran | Appels |
|---|---|
| Accueil, Pays | `GET /contrees`, `GET /indications` (comptage des plantes par pays) |
| Maladie | `GET /maladies?id_contree=…` (toutes, urgences comprises) |
| Écran maladie | `GET /maladies/:id` |
| Plantes du pays | `GET /indications` (filtre `maladie.id_contree`, dédoublonnage par plante) |
| Fiche plante | `GET /plantes/:id`, `GET /indications/:id`, `GET /maladies/:id` (autres plantes de la maladie) |
| Recherche | `GET /plantes`, `GET /maladies?id_contree=…`, `GET /indications` |
| Micro | `GET /maladies?id_contree=…`, `GET /vitamines?id_contree=…`, `GET /plantes` |

Les listes sont gardées en mémoire pour la session (pas de cache disque, voir « en ligne
uniquement » dans le README). `GET /indications` est chargé une fois par session.

## Langue et audio

- Textes d'interface en français et en anglais ; en fɔngbè, les textes non traduits restent en
  français (jamais de traduction inventée).
- Le contenu de l'API est en français ; une note le signale en anglais et en fɔngbè.
- Voix : mp3 d'interface s'il existe, sinon voix du téléphone en français/anglais. **Jamais de
  synthèse vocale en fɔngbè** : seuls les enregistrements sont joués.
- Narratif de la recette (`narratif_francais`, `narratif_fon`, `narratif_fon_audio_url`) : affiché
  juste après « Attention » ; lu automatiquement en français si l'audio est activé ; en fɔngbè,
  enregistrement seulement ; en anglais, texte français à la demande.

## Lecture à voix haute (fonctionnement)

- **Préparation pendant le splash** : le moteur de voix du téléphone met 1 à 3 s à démarrer sur
  Android ; il est créé et réglé dans la langue de l'utilisateur pendant les 6 s du splash
  (`AudioGuideService.warmUp`). La langue n'est changée que si elle diffère de la précédente.
- **Lecture déclarée par chaque page** (`CataloguePage.narration`) : la consigne est lue dès
  l'ouverture, sans attendre le réseau ; ce qui dépend des données (nom et plantes d'une maladie,
  narratif d'une plante, geste d'une méthode) est lu dès leur arrivée, que le texte soit visible
  à l'écran ou non.
- **Une seule voix à la fois** : ouvrir un écran coupe la lecture du précédent ; fermer un écran ne
  coupe pas celle du suivant.
- **Textes lus automatiquement** : accueil, listes (Maladies, Plantes du pays, Pays, Recherche),
  écran maladie (nom, « À savoir avant tout » pour une urgence, plantes proposées), fiche plante
  (narratif en français, sinon nom et description ; nom seul en anglais et en fɔngbè), méthode
  (nom et geste), onboarding, micro.
- Les mp3 enregistrés (`assets/audio/`) restent prioritaires sur la voix du téléphone : ils sont
  instantanés et de meilleure qualité, et ce sont les seuls possibles en fɔngbè.

## Photos

- `GET /plantes/:id` → `photos[]` avec `url` (HTTPS) et `credit`. Galerie horizontale, crédit sous
  chaque photo (« © auteur, licence, source »), « Photo indisponible » si le chargement échoue.
- Les photos Cloudinary sont demandées en version allégée (`w_800,c_limit,q_auto,f_auto`), servies
  en JPEG ou WebP. Un lien non HTTPS n'est jamais affiché.

## Réseau

- Délais : 30 s pour se connecter, 75 s pour la réponse (réveil du serveur de test gratuit).
- Après 6 s de chargement : « Le serveur démarre, cela peut prendre jusqu'à une minute… ».
- Hors ligne : « Pas de connexion internet » + Réessayer ; autre erreur : « Contenu indisponible ».

## Organisation du code

| Emplacement | Rôle |
|---|---|
| `lib/core/api/public_api.dart` | Client GET Dio, URL par environnement (`API_BASE_URL`), délais et erreurs |
| `lib/features/catalogue/domain/` | Entités Dart sans parsing JSON ni dépendance Flutter |
| `lib/features/catalogue/data/` | Requêtes et parsing manuel des sorties de l'API |
| `lib/features/catalogue/presentation/controllers/` | Listes, détails, recettes du pays, pays sélectionné |
| `lib/features/catalogue/presentation/screens/` | Listes, écran maladie, fiche plante, pays, plantes du pays, recherche, micro |
| `lib/features/catalogue/presentation/widgets/` | Page commune (🏠, 🔊, recherche), états, cartes, galerie, audio |
| `lib/features/catalogue/domain/concern_matcher.dart` | Rapprochement de la phrase dictée avec maladies, plantes, vitamines |
| `lib/core/audio/` | Service audio, narration des écrans, boutons 🔊, dictée |
| `lib/app/router/app_router.dart` | Routes top-level, paramètres validés |

## Vérification

```bash
flutter analyze
flutter test
flutter build apk --release
```

Les tests utilisent des réponses enregistrées (`test/fixtures/catalogue.json`) et un adaptateur Dio
de test : aucune donnée réelle n'est créée ni supprimée.

Validation du 22 décembre 2026 : `flutter analyze` sans problème, 59 tests réussis (démarrage
splash 6 s → langue + voix → onboarding → accueil, petit écran avec texte agrandi, parcours de la
maquette, écran Pays, recherche de maladies, fiche dans l'ordre de la maquette, micro, crédits des
photos, version allégée des images). Non vérifié en automatique : la voix et la dictée sur un vrai
téléphone, et le chargement réel d'une photo dans l'app (vérifié côté API : JPEG servi).
