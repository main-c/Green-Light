# Green Light

Application Flutter (Android, iPhone, web) pour apprendre par cœur les questions du test théorique G1 de l'Ontario, en français et en anglais.

## Lancer l'app

```bash
cd app
flutter run -d web-server --web-port 8080   # tester sur l'ordinateur (ouvrir localhost:8080)
flutter run                # sur un téléphone Android branché
flutter build apk          # fichier .apk Android
flutter build ios          # iPhone : nécessite un Mac avec Xcode
flutter test               # tests de la logique
```

## Architecture

```
lib/
  data/question.dart          modèle Question (FR/EN, image facultative, section)
  data/progress_store.dart    sauvegarde locale (shared_preferences)
  logic/srs.dart              répétition espacée (boîtes de Leitner 1→5)
  logic/session_builder.dart  choix des questions pour chaque mode
  logic/quiz_controller.dart  moteur de quiz commun à tous les modes
  logic/profile.dart          XP, niveaux, série de jours, examens
  logic/badges.dart           badges
  logic/app_state.dart        état global (AppScope)
  logic/game_fx.dart          sons + vibrations de chaque événement de jeu
  logic/sound_service.dart    lecture des effets sonores (audioplayers, préchargés)
  l10n/strings.dart           textes de l'interface FR/EN
  ui/                         thème, écrans, widgets
```

## Ajouter des questions

Les questions sont dans `assets/data/questions.json`, générées par `tools/build_bank.py`.
Chaque question suit ce format (l'image et l'une des deux langues sont facultatives ;
si une langue manque, l'app affiche l'autre) :

```json
{
  "id": "unique-id",
  "category": "signs | rules",
  "chapter": null,
  "image": "assets/images/xxx.png",
  "fr": {"q": "Texte de la question", "answers": ["...", "..."], "correct": 0},
  "en": {"q": "Question text", "answers": ["...", "..."], "correct": 0}
}
```

`"q": ""` affiche « Que signifie ce panneau ? ». Les 937 questions anglaises supplémentaires
(sections du guide officiel, sans images) sont en attente dans `tools/extra_en_pending.json`.

## Sons

Les effets sonores (`assets/sounds/*.wav`) sont synthétisés par `tools/make_sounds.py`
(bibliothèque standard Python uniquement, aucun son téléchargé) :

```bash
python3 -I tools/make_sounds.py
```
