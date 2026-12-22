# Ama - Parcours complets : utilisateur (app mobile) et administrateur (panel)

Ce document décrit **ce que fait chaque personne, écran par écran**, dans les deux applications
qui utilisent l'API Afro Mansin :

- **l'app mobile « Ama »** (Flutter, Android/iOS), pour le grand public ;
- **le panel d'administration** (React, navigateur), pour l'équipe qui saisit le catalogue.

Pour chaque écran : ce que l'utilisateur voit, ce qu'il peut faire, et les appels API utilisés.
Le détail des routes (entrées, sorties, erreurs) est dans le [guide API client](api-client.md) et
le [guide API admin](api-admin.md). Une présentation sans jargon technique est dans
[comment-fonctionne-ama.txt](comment-fonctionne-ama.txt).

- Mis à jour : 22 décembre 2026.
- Environnement de test : API `https://afro-mansin-api.onrender.com`, base Neon, fichiers sur
  Cloudinary, panel sur Vercel (voir [Hébergement de test](#6-hébergement-de-test)).
- Les identifiants cités (Bénin = 2, Constipation = 2, Ail = 11…) sont ceux de la base de test au
  22/12/2026 ; ils changent si la base est réimportée. Ne jamais les coder en dur.
- Les textes médicaux cités illustrent l'affichage ; leur présence ne vaut pas validation médicale.

Pour voir les diagrammes, ouvrir l'aperçu Markdown d'un éditeur qui gère Mermaid (VS Code :
`Ctrl+Shift+V`).

## Sommaire

1. [Vue d'ensemble](#1-vue-densemble)
2. [Parcours utilisateur - app mobile](#2-parcours-utilisateur---app-mobile)
3. [Parcours administrateur - panel](#3-parcours-administrateur---panel)
4. [Le catalogue actuel](#4-le-catalogue-actuel)
5. [Règles à connaître](#5-règles-à-connaître)
6. [Hébergement de test](#6-hébergement-de-test)
7. [Ce qui n'existe pas encore](#7-ce-qui-nexiste-pas-encore)

## 1. Vue d'ensemble

```mermaid
flowchart LR
    U["Utilisateur<br/>app mobile Ama"] -- "lectures publiques (GET)<br/>sans compte" --> API["API Afro Mansin<br/>(Render)"]
    A["Administrateur<br/>panel web"] -- "lectures + écritures<br/>avec connexion (JWT)" --> API
    API --> DB[("Base PostgreSQL<br/>(Neon)")]
    A -- "envoi direct des photos/audio<br/>(signé par l'API)" --> CL[("Cloudinary<br/>fichiers")]
    U -- "affiche les photos<br/>et lit les audios" --> CL
```

- **Le grand public n'a pas de compte.** L'app ne fait que lire le catalogue. Rien n'est envoyé
  sur l'utilisateur ; seuls la langue, le réglage de la voix, le pays choisi et « onboarding vu »
  sont gardés sur le téléphone.
- **L'administrateur se connecte** (email + mot de passe) et modifie le catalogue. Toute
  modification est visible **immédiatement** dans l'app : il n'y a ni brouillon ni publication.
- **L'app est en ligne uniquement** (pas de mode hors connexion pour l'instant).
- **Voix** : la voix du téléphone est préparée pendant le splash, pour que chaque écran parle dès
  son ouverture ; ouvrir un écran coupe la lecture du précédent.
- **Langues de l'app** : français, anglais, fɔngbè. **Le contenu des fiches** (descriptions,
  recettes) est saisi en français ; les noms locaux et le narratif fɔngbè sont saisis à part.

## 2. Parcours utilisateur - app mobile

### 2.1 Carte du parcours

```mermaid
flowchart TD
    S["Splash animé ~6 s"] --> L{"Première ouverture ?"}
    L -- oui --> LG["Langue + guidage vocal<br/>(un seul écran)"]
    LG --> OB["Onboarding 4 pages"]
    OB --> H["Accueil"]
    L -- non --> H
    H --> MAL["Maladie<br/>(maladies du pays, urgences en rouge)"]
    H --> PL["Plantes<br/>(toutes les plantes du pays)"]
    H --> PA["Pays<br/>(changer de pays)"]
    H --> RE["Recherche<br/>(plantes, noms locaux, maladies)"]
    H --> MI["Micro<br/>(dire son problème)"]
    MAL --> MD["Écran maladie<br/>règles d'hygiène + plantes proposées"]
    MD --> FP["Fiche plante + recette"]
    PL --> FP
    RE --> FP
    RE --> MD
    MI --> FP
    MI --> MD
    FP --> AUT["Autres plantes contre la même maladie"]
    AUT --> FP
```

Sur **tous les écrans du catalogue** : en haut, le titre, un bouton **🏠** (retour direct à
l'accueil) et un bouton **🔊/🔇** (couper ou remettre la voix) ; juste en dessous, la **barre de
recherche avec son micro** ; en bas, l'avertissement « Informations à titre indicatif. Ne
remplace pas un avis médical. »

### 2.2 Splash (environ 6 secondes)

Fond vert, des ondes partent du logo (comme une goutte sur l'eau), le logo « Ama » apparaît, puis
« Plantes médicinales d'Afrique » et « Français · Fɔngbè · English ». Une barre ocre avance
pendant les 6 secondes. Ensuite :

- première ouverture (ou langue/voix jamais réglées) → **écran Langue** ;
- langue réglée mais onboarding jamais vu → **onboarding** ;
- sinon → **accueil**.

Aucun appel API.

### 2.3 Langue et guidage vocal (un seul écran)

- Titre « Choisissez votre langue », sous-titré en fɔngbè et en anglais.
- Les trois langues sont **présentées à voix haute une par une** (la carte concernée s'agrandit).
- L'utilisateur touche **Français, Fɔngbè ou English** : la carte se coche, et la question du
  guidage vocal est posée dans cette langue.
- Carte **« Guidage vocal »** avec un interrupteur, **activé par défaut** : les conseils sont lus à
  voix haute ; désactivé, l'app est silencieuse (les boutons 🔊 restent utilisables).
- **« Continuer »** (grisé tant qu'aucune langue n'est choisie) enregistre les deux réglages.

Le même écran s'ouvre plus tard depuis l'icône **langue** de l'accueil, pour changer de langue ou
de réglage de voix. Aucun appel API.

### 2.4 Onboarding (première ouverture seulement)

Quatre pages, chacune avec une grande image, un titre et un texte, **lues à voix haute** si le
guidage vocal est activé. Boutons « Passer », « Suivant », puis « Commencer ».

| Page | Titre | Ce qu'elle explique |
|---|---|---|
| 1 | Les plantes qui soignent, à portée de main | Ce qu'est Ama : plantes médicinales d'Afrique, noms dans vos langues, usages, précautions |
| 2 | Par maladie, par plante ou par pays | Les trois entrées de l'accueil (tuiles Maladie, Plantes, Pays) |
| 3 | Écoutez, cherchez, parlez | Les fiches se lisent à voix haute ; recherche par nom local ; micro |
| 4 | Avant de commencer | La phrase de sécurité : « Les conseils contenus dans cette application ne représentent aucunement une consultation médicale et ne peuvent pas se substituer à elle. » |

Aucun appel API.

### 2.5 Accueil

- En-tête : logo Ama, **🔊/🔇**, icône **langue**, et **📍 pays actuel** (Bénin par défaut).
- Titre « Que recherchez-vous ? » avec un bouton pour réécouter l'introduction, lue à
  l'ouverture si la voix est activée : « Que voulez-vous faire ? Chercher par maladie, parcourir
  les plantes, ou changer de pays. »
- **Barre de recherche** « Rechercher une plante, un nom, une maladie… » et **bouton micro**.
- Trois grands boutons : **Maladie**, **Plantes**, **Pays** (le bouton Pays affiche le nom du pays
  choisi et « Changer de pays »).

Appel : `GET /contrees` (pour connaître le pays par défaut et son identifiant).

Le **pays** est mémorisé sur le téléphone (son identifiant). S'il n'existe plus dans l'API (base
réimportée), l'app revient au **Bénin** par son nom, sinon au premier pays.

### 2.6 Maladie → maladies du pays

Liste de **toutes les maladies du pays**, par ordre alphabétique, **urgences comprises** : une
urgence est signalée en **rouge** avec une icône d'urgence. Un champ permet de filtrer la liste,
chaque ligne a un 🔊 qui lit le nom. La consigne « Choisissez une maladie ou un symptôme. » est lue
à l'ouverture.

Appel : `GET /maladies?id_contree=2` (toutes les maladies du Bénin).

Exemple réel : 71 maladies au Bénin, de « Allergies », « Amibiase », « Anémie »… à « Vermifuge ».

### 2.7 Écran maladie

Titre de la maladie et pays, puis :

- **« Règles d'hygiène »** (ou **« À savoir avant tout »**, en rouge, pour une urgence) ;
- **« Plantes proposées »** : une ligne par plante utilisée contre cette maladie ;
- **« Méthodes non végétales »** si l'équipe en a saisi (gestes de premiers secours) ;
- « Contenu à venir » si la maladie n'a encore ni plante ni méthode.

À l'ouverture, si la voix est activée, l'écran lit le nom de la maladie, « À savoir avant tout »
pour une urgence, puis la liste des plantes proposées.

Appel : `GET /maladies/2` (la maladie avec ses recettes et leurs plantes).

Exemple réel : **Constipation** (Bénin) → 7 plantes proposées : Papayer, Séné africain,
Tamarinier, Aloès africain, Baobab, Dattier du désert, Aloès géant ouest-africain.

### 2.8 Fiche plante (avec sa recette)

C'est l'écran principal. Il s'ouvre, quand c'est possible, **avec une recette** (le couple
maladie + plante dans le pays), pour afficher le narratif, la préparation et la posologie. Ordre
d'affichage :

1. **Nom** de la plante (🔊 pour l'entendre), **nom scientifique**, famille.
2. « Les fiches des plantes sont en français pour le moment » (si l'app est en anglais ou en
   fɔngbè).
3. **Noms dans les langues** (anglais, fon, yoruba, goun, dendi…) ; ▶ si un enregistrement du nom
   existe.
4. **Attention** (mise en garde spéciale) et **Contre-indications**, en rouge.
5. **« L'essentiel à écouter »** : le narratif de la recette, un texte continu qui résume tout.
   - en français : **lu automatiquement** si la voix est activée, et 🔊 pour le réécouter ;
   - en fɔngbè : le texte fon est affiché avec « textes provisoires » ; il ne se lit **que** si un
     enregistrement existe (le téléphone ne sait pas prononcer le fɔngbè) ;
   - en anglais : le texte français, lu seulement sur demande.
6. **Photos** (défilent à l'horizontale), avec le **crédit** sous chacune
   (ex. « © Ivar Leidus, CC BY-SA 4.0, Wikimedia Commons »). Sans photo : « Aucune photo
   disponible ». Les photos Cloudinary sont chargées en version allégée (800 px de large).
7. **Description**.
8. **Recette** (titre = la maladie) : rappel médical, **Méthode de préparation**, **Posologie**,
   **Règles hygiéno-diététiques**.
9. **Partie utile**, **Effets indésirables connus** (rouge), **Répartition**, **Reconnaître la plante**.
10. **« Autres plantes contre la même maladie »** (dans le même pays).
11. **Référence bibliographique**.
12. **Autres recettes** de cette plante (autres maladies), s'il y en a.

Chaque section de texte a un 🔊 qui la lit en français. La lecture automatique démarre dès que la
fiche est chargée, même si le narratif n'est pas encore visible à l'écran.

Appels : `GET /plantes/11` (plante, noms locaux, photos, autres recettes),
`GET /indications/18` (la recette : préparation, posologie, narratifs),
`GET /maladies/<id_maladie>` (pour « Autres plantes contre la même maladie »).

Exemple réel : **Ail** (*Allium sativum*), recette « Hypertension (prévention, adjuvant) » ;
noms : Garlic (anglais), Ayin (fon), Ayu (yoruba), Ayin (goun) ; photo d'Ivar Leidus. Narratif
français : « Ail (Allium sativum) est une plante traditionnellement utilisée au Bénin en cas
d'hypertension (prévention, adjuvant)… ».

### 2.9 Plantes → toutes les plantes du pays

Liste alphabétique de **toutes les plantes ayant au moins une recette dans le pays**, avec nom
scientifique, 🔊, et un filtre par nom. Un appui ouvre la fiche **avec une recette du pays**.

Appel : `GET /indications` (toutes les recettes, avec leur maladie - donc leur pays - et leur
plante) ; l'app en déduit les plantes du pays.

Exemple réel : 75 plantes au Bénin, de « Acajou du Sénégal, Cailcédrat » à « Vitex jaune ».
Les 10 premières de la liste ont une photo.

### 2.10 Pays

Liste des pays de la maquette (Algérie, Bénin, Burkina Faso, Cameroun, Côte d'Ivoire, Ghana,
Guinée, Mali, Maroc, Niger, Nigéria, Sénégal, Togo, Tunisie, Zambie) **et** de ceux de l'API.

- Pays **avec des plantes** : sélectionnable, avec son nombre de plantes (« 75 plantes 🌿 ») ;
  le pays actuel est coché.
- Pays **sans données** : grisé, « Bientôt disponible pour ce pays », non sélectionnable.
- Choisir un pays : il est mémorisé, son nom est dit à voix haute, retour à l'écran précédent.
  Toutes les listes suivent ensuite ce pays.

Appels : `GET /contrees`, `GET /indications` (pour compter les plantes de chaque pays).

### 2.11 Recherche

Champ « Rechercher une plante, un nom, une maladie… » (accents et majuscules ignorés).
Résultats en deux groupes :

- **Maladies** du pays dont le nom correspond → écran maladie ;
- **Plantes** dont le nom français, le nom scientifique **ou un nom local** correspond → fiche
  (avec une recette du pays si elle existe).

Exemples : « ayin » trouve l'Ail (nom fon) ; « constip » trouve la maladie Constipation.

Appels : `GET /plantes` (avec noms locaux), `GET /maladies?id_contree=2`, `GET /indications`.
La recherche est faite **dans l'app** : l'API n'a pas de moteur de recherche.

### 2.12 Micro (« Dire votre préoccupation »)

Gros bouton micro : l'utilisateur dit son problème (« je suis constipé », « je me suis brûlé ») ou
le nom d'une plante. La dictée du téléphone fonctionne en **français et en anglais** ; en fɔngbè,
elle utilise le français (noms locaux courants compris), et un message le signale. Un champ texte
permet aussi d'écrire.

- **Une seule réponse claire** (la personne a nommé la maladie ou la plante) → ouverture directe.
- **Symptôme vague** (« mal au ventre ») → **propositions** à toucher, jamais d'ouverture directe
  (un mal de ventre peut avoir d'autres causes).
- **Rien trouvé** → raccourcis vers Maladies, Toutes les plantes et Pays.
- Phrase non comprise → « Je n'ai pas bien entendu… » ; micro refusé ou absent → « Micro
  indisponible » et saisie au clavier.

Appels : `GET /maladies?id_contree=2`, `GET /vitamines?id_contree=2`, `GET /plantes`.

### 2.13 Réseau et erreurs

- **Chargement long** (le serveur de test s'endort après 15 min sans requête) : après 6 s,
  « Le serveur démarre, cela peut prendre jusqu'à une minute… ». L'app attend jusqu'à 75 s.
- **Pas de connexion** : « Pas de connexion internet » + bouton **Réessayer**.
- **Erreur serveur ou contenu absent** : « Contenu indisponible » + Réessayer.
- **Lien invalide** : « Lien invalide », sans appel réseau.

### 2.14 Rubriques non affichées sur l'accueil

Les écrans **Vitamines**, **Urgences** et **méthodes** existent encore dans l'app (liens directs et
résultats du micro), mais n'ont plus d'entrée sur l'accueil, conformément à la maquette des
retours client. Les urgences sont visibles dans la liste Maladie, en rouge.

## 3. Parcours administrateur - panel

### 3.1 Carte du parcours

```mermaid
flowchart TD
    C["Connexion<br/>email + mot de passe"] --> D["Vue d'ensemble"]
    D --> CAT["Catalogue :<br/>Plantes, Maladies, Urgences,<br/>Vitamines, Méthodes"]
    D --> ASSO["Associations :<br/>Recettes, Méthodes associées,<br/>Sources de vitamines, Noms locaux, Photos"]
    D --> REF["Référentiels :<br/>Pays, Langues"]
    D --> EQ["Équipe :<br/>Administrateurs"]
    CAT --> LISTE["Liste : recherche, pages,<br/>Consulter / Modifier / Supprimer"]
    ASSO --> LISTE
    REF --> LISTE
    LISTE --> FORM["Formulaire Ajouter / Modifier"]
    FORM --> UP["Envoi de photo ou d'audio<br/>(Cloudinary)"]
    FORM --> OK["Enregistrer : visible<br/>immédiatement dans l'app"]
```

### 3.2 Connexion

Page « Connexion » : adresse e-mail et mot de passe. Les comptes sont créés par un autre admin
(rubrique Administrateurs) ou, pour le tout premier, en ligne de commande (`pnpm seed:admin`,
voir [api/README.md](../api/README.md)). Les mots de passe ne sont jamais écrits dans la doc.

- La session est **gardée au rechargement de la page** (stockée dans le navigateur) pendant la
  durée du jeton, **24 heures**, ou jusqu'au clic sur **Déconnexion**.
- Session expirée ou refusée par le serveur → retour à la connexion avec un message.

Appel : `POST /auth/login` → jeton JWT, envoyé ensuite avec chaque écriture.

### 3.3 Les écrans de liste

Chaque rubrique est un tableau : **recherche** (ignore accents et majuscules), **10 lignes par
page**, bouton **Ajouter**, et pour chaque ligne **👁 Consulter**, **✎ Modifier**, **🗑 Supprimer**.

- Les colonnes qui désignent une autre fiche affichent son **nom** (ex. la plante d'une photo),
  pas un numéro.
- Les **photos** s'affichent en **vignettes** (clic = image en grand) ; les **audios** avec un
  petit lecteur. Jamais de lien brut.
- **Consulter** ouvre la fiche détaillée ; pour une plante : ses champs, ses noms locaux, ses
  recettes, la **galerie de ses photos avec leurs crédits**, et des raccourcis « Enrichir cette
  plante » (Recettes, Noms locaux, Photos, Sources).

### 3.4 Ordre de saisie d'une nouvelle plante (exemple complet)

1. **Référentiels > Pays** : le pays existe-t-il ? Sinon l'ajouter (nom).
2. **Référentiels > Langues** : les langues des noms locaux existent-elles (Fon, Yoruba…) ?
3. **Catalogue > Plantes** > Ajouter : nom français, nom scientifique (unique), famille,
   description, répartition, reconnaissance, partie utile, contre-indications, effets
   indésirables, mise en garde, références.
4. **Associations > Photos** > Ajouter : choisir la plante, le type (gros plan, feuille, partie
   utile, autre), puis **« Choisir une photo »** : l'image est envoyée et le lien se remplit seul,
   avec un aperçu. Renseigner le **crédit** (auteur, licence, source) pour toute photo trouvée
   sur internet.
5. **Associations > Noms locaux** > Ajouter : plante, langue, nom (variantes séparées par « / »),
   et éventuellement **« Choisir un fichier audio »** pour la prononciation.
6. **Catalogue > Maladies** (ou **Urgences**) > Ajouter : nom, pays, règles d'hygiène.
7. **Associations > Recettes** > Ajouter : maladie, plante, méthode de préparation, posologie,
   règles hygiéno-diététiques, **narratif en français** (lu à voix haute dans l'app), **narratif
   en fɔngbè** (à faire valider), **enregistrement du narratif fɔngbè** (fichier audio).
8. Ouvrir l'app : la plante apparaît dans Plantes, dans la maladie, et dans la recherche.

### 3.5 Urgences

- **Créer** une urgence : rubrique **Urgences** > Ajouter. Dans l'app, elle apparaît en **rouge**
  dans la liste Maladie, avec « À savoir avant tout ».
- **Passer une maladie existante en urgence** (ou l'inverse) : la modifier (✎) et cocher
  **« Urgence : affichée en rouge dans l'app »**. Elle change alors de rubrique dans le panel.
- Gestes non végétaux (premiers secours) : **Catalogue > Méthodes** (même pays), puis
  **Associations > Méthodes associées** pour les lier à l'urgence.

### 3.6 Envoi de photos et d'audio

Les fichiers ne transitent pas par le serveur : le panel demande une **autorisation signée**
(`POST /uploads/signature`, valable une heure) puis envoie le fichier **directement à Cloudinary**,
qui renvoie un lien `https://res.cloudinary.com/…` ; c'est ce lien qui est enregistré.

| Type | Formats | Taille max. | Dossier Cloudinary |
|---|---|---|---|
| Photo | JPEG, PNG, WebP | 10 Mo | `ama/plantes` |
| Audio | MP3, M4A, WAV, OGG | 20 Mo | `ama/audio` |

Un lien HTTPS peut aussi être collé à la main. Supprimer une photo dans le panel retire sa
référence ; le fichier reste sur Cloudinary.

### 3.7 Suppressions

Supprimer une plante supprime aussi ses photos (références), noms locaux et recettes ; supprimer
une maladie supprime ses recettes. Un pays ou une langue encore utilisés ne peuvent pas être
supprimés. Détail : [guide API admin](api-admin.md#suppressions-et-limites-actuelles).

## 4. Le catalogue actuel

Importé le 22/12/2026 depuis la maquette « retours client » (`scripts/import_maquette.py`) :

| Élément | Quantité |
|---|---|
| Pays | 2 : Bénin (75 plantes, 71 maladies), Sénégal (6 plantes, 6 maladies) |
| Plantes | 75 |
| Maladies | 77, **aucune marquée urgence** pour l'instant (à cocher dans le panel) |
| Recettes | 183, toutes avec un narratif français ; 176 avec un narratif fɔngbè (brouillon) |
| Noms locaux | 123 (anglais, fon, yoruba, goun, dendi) |
| Photos | 10 (les 10 premières plantes de la liste du Bénin), sous licence libre avec crédit |
| Vitamines, méthodes | 0 |
| Enregistrements audio | 0 |

## 5. Règles à connaître

- **Pas de voix de synthèse en fɔngbè** : le téléphone ne sait pas le prononcer. Le fɔngbè ne
  s'entend que par des enregistrements (mp3), à fournir.
- **Textes fɔngbè = brouillons** tant qu'un locuteur natif ne les a pas validés ; l'app l'indique.
- **Avertissement médical** : sur l'écran de langue, à la fin de l'onboarding, et en bas des
  écrans du catalogue.
- **Photos sous licence libre** (CC BY, CC BY-SA) : le crédit est obligatoire ; l'app l'affiche.
- **Médias en HTTPS uniquement** : l'app n'affiche ni ne lit un lien `http://`.

## 6. Hébergement de test

| Brique | Service | Adresse / remarque |
|---|---|---|
| API | Render (gratuit, Frankfurt) | `https://afro-mansin-api.onrender.com` ; s'endort après 15 min sans requête |
| Base | Neon PostgreSQL (gratuit, Frankfurt) | s'endort après 5 min ; se réveille seule |
| Fichiers | Cloudinary (gratuit) | photos et audio |
| Panel | Vercel | variable `VITE_API_URL` = adresse de l'API |
| Réveil | cron externe (ex. cron-job.org) | `GET /health` toutes les 5 min, sans toucher la base |
| Doc interactive | Swagger | `https://afro-mansin-api.onrender.com/docs` |

## 7. Ce qui n'existe pas encore

- Mode hors connexion et cache des fiches sur le téléphone.
- Compte utilisateur, favoris, historique.
- Suivi post-utilisation à 48 h (routes présentes dans l'API, reporté côté produit).
- Traduction des fiches (le contenu reste en français) et enregistrements fɔngbè.
- Photos pour 65 plantes et narratifs fɔngbè validés.
