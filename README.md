# Learn Kanji

An offline Android app that helps Indonesian speakers learn kanji and vocabulary from JLPT N5 to N2.

Most kanji resources explain meanings in English. This app shows them in Indonesian, teaches kanji in a fixed level order, and works without an internet connection.

> Status: in active development.

## Features

- **979 kanji and about 3,400 words**, studied in order from N5 to N2
- **Spaced repetition** using the FSRS algorithm to schedule reviews
- **JLPT-style multiple-choice questions** for reading and writing words
- **Offline dictionary** for kanji and vocabulary
- **Progress statistics**, including a 14-day chart and progress per level
- **Adjustable daily target** and study reminders
- **Backup and restore**, plus editable meanings and readings
- **Light and dark themes**

## Tech stack

| Part | Tools |
|---|---|
| App | Flutter, Dart, GetX |
| Database | SQLite with Drift |
| Review scheduling | FSRS |
| Data pipeline | Python |
| Testing | flutter_test, pytest |

## How it works

```text
Open kanji and JLPT data
        |
        v
Python pipeline: parse, order, translate, check
        |
        v
content.db (bundled with the app)  +  user.db (study progress)
        |
        v
Flutter app
```

Learning content and study progress are kept in two separate databases, so updating the content does not overwrite the user's progress.

The app code is split into four layers: `core`, `domain`, `data`, and `presentation`.

## Project structure

```text
app/        Flutter application and tests
pipeline/   Python data pipeline and tests
data/       Indonesian translations and glossary
docs/       Design documents and plans
```

## Getting started

Requirements: Flutter with Dart 3.14 or later, Python 3.11 or later, and an Android device or emulator.

The database and fonts are not stored in this repository, so build them first:

```bash
cd pipeline
pip install -r requirements.txt
python -X utf8 -m kanjiapp_pipeline fetch
python -X utf8 -m kanjiapp_pipeline build
python -X utf8 -m kanjiapp_pipeline fonts
python -X utf8 -m kanjiapp_pipeline app
```

Then run the app:

```bash
cd ../app
flutter pub get
flutter run
```

## Tests

```bash
cd app
flutter test

cd ../pipeline
python -m pytest
```

## Use of AI

This project was developed with AI assistance. The Indonesian meanings were translated from English with AI, and entries that still need review are marked in the app.

## Data sources and credits

- **KANJIDIC2 and KRADFILE**: Electronic Dictionary Research and Development Group (EDRDG), CC BY-SA 4.0
- **JLPT level lists**: Jonathan Waller (tanos.co.uk), CC BY, through [kanji-data](https://github.com/davidluzgouveia/kanji-data) by David Luz Gouveia (MIT) and [open-anki-jlpt-decks](https://github.com/jamsinclair/open-anki-jlpt-decks) by Jam Sinclair (MIT)
- **Fonts**: Noto Serif JP, Klee One, and Literata, SIL Open Font License 1.1

## Author

Mochammad Rizky Firdaus, [github.com/clyke02](https://github.com/clyke02)
