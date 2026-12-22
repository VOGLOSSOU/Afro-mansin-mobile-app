# Fichiers audio d'interface - Ama

Ce dossier reçoit les enregistrements audio courts de l'interface, classés par langue :
- `assets/audio/fr/` - Français
- `assets/audio/en/` - Anglais
- `assets/audio/fon/` - Fɔngbè (Fon)

L'application lit **en priorité** le fichier `.mp3` correspondant s'il est présent dans le bundle.
- Pour **Français** et **Anglais**, si le `.mp3` est absent, la synthèse vocale du téléphone (`flutter_tts`) prend automatiquement le relais.
- Pour **Fɔngbè**, la synthèse vocale du téléphone n'est **jamais** utilisée (prononciation inadaptée). Il suffit de déposer les fichiers `.mp3` ci-dessous dans `assets/audio/fon/` pour activer la voix native sans modifier le code.

## Liste des enregistrements à fournir (notamment en Fɔngbè)

| Nom du fichier | Usage dans l'app | Durée conseillée | Texte français de référence |
|---|---|---|---|
| `welcome_langs.mp3` | Intro avant le zoom des langues | 2-3 s | « Bienvenue sur Ama. Choisissez votre langue. » |
| `lang_fr.mp3` | Évoque la carte Français (zoom) | 1 s | « Français » |
| `lang_fon.mp3` | Évoque la carte Fɔngbè (zoom) | 1 s | « Fɔngbè » |
| `lang_en.mp3` | Évoque la carte Anglais (zoom) | 1 s | « English » |
| `speaker_prompt.mp3` | Question du guidage vocal, posée après le choix de la langue (même écran) | 3-4 s | « Voulez-vous activer le haut-parleur pour écouter les conseils ? » |
| `safety_phrase.mp3` | Phrase de sécurité (onboarding) | 6-8 s | « Les conseils contenus dans cette application ne représentent aucunement une consultation médicale et ne peuvent pas se substituer à elle. » |
| `home_intro.mp3` | Accueil (Maladie / Plantes / Pays) | 5-6 s | « Que voulez-vous faire ? Chercher par maladie, parcourir les plantes, ou changer de pays. » |
| `voice_prompt.mp3` | Invite du bouton micro (recherche vocale) | 2-3 s | « Touchez le micro et dites votre problème ou le nom d'une plante. » |
