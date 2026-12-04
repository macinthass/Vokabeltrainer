<div align="center">

<img src="Vokabeltrainer/Assets.xcassets/AppIcon.appiconset/icon_mac_256.png" width="128" alt="Vokabeltrainer app icon">

# Vokabeltrainer

**A Latin vocabulary and grammar trainer for Mac, iPhone and iPad**

![Platforms](https://img.shields.io/badge/platforms-macOS%20%7C%20iOS%20%7C%20iPadOS-lightgrey)
![Swift](https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
![Built with Claude Code](https://img.shields.io/badge/built%20with-Claude%20Code-D97757)
![Version](https://img.shields.io/badge/version-1.0-2E7D32)
![License](https://img.shields.io/badge/license-MIT-blue)

</div>

---

## About

Vokabeltrainer is a native SwiftUI app I built to help with my own Latin studies. It turns a chapter-based vocabulary list into flashcards, graded tests and quick games, and adds grammar tables for conjugations and declensions. One codebase runs on macOS, iPhone and iPad.

It's also the first app I've ever built. I work in IT as an Apple platform and Jamf engineer, not as a software developer, so I approached it the way I approach any change to a managed fleet: describe the goal clearly, build in small steps with Claude Code, review every change, test it on each platform, and keep iterating until it behaves the way users expect.

The interface is in German, and the vocabulary is Latin to German. The word list follows the *Ars Latina 2* textbook (Schöningh). This is a private study aid and is not affiliated with the publisher.

## Screenshots

<p align="center">
  <img src="docs/screenshots/start.png" width="49%" alt="Start screen">
  <img src="docs/screenshots/blitz.png" width="49%" alt="Blitz round with four answer choices">
</p>
<p align="center">
  <img src="docs/screenshots/memory.png" width="49%" alt="Memory game">
  <img src="docs/screenshots/hangman.png" width="49%" alt="Hangman game">
</p>
<p align="center">
  <img src="docs/screenshots/about.png" width="30%" alt="About window">
</p>

## Features

### Learn
| | |
|---|---|
| **Chapters** | 273 words across 7 chapters, each with search and a "learned" status per word |
| **Flashcards** | Latin on the front, German on the back. For the 136 verbs, the principal parts start hidden and can be revealed one at a time |
| **Grammar** | Conjugation and declension tables (tenses, moods, active and passive, cases, pronouns) to study or fill in, plus quizzes on single forms |

### Practice
| | |
|---|---|
| **Vocabulary test** | Pick chapters and direction (Latin to German or back), answer, and get a school grade, a Latin verdict and a list of mistakes |
| **Mistakes list** | Wrong answers are collected automatically so they can be practiced again |
| **Memory** | Match each Latin word with its German meaning |
| **Hangman** | Spell the answer letter by letter. Every mistake adds to the drawing, every perfect word removes a piece |
| **Blitz round** | 60 seconds, four choices per word, and a record that survives restarts |

### Track progress
| | |
|---|---|
| **Leaderboard** | Best results for tests and each game, with key stats and a history over time |
| **Certificate** | An animated certificate at the end of each test, styled by the grade achieved |
| **Progress sync** | Export learning progress as a small file and import it on another device |

## How it's built

- **SwiftUI, one codebase:** a sidebar layout on Mac and iPad that becomes a navigation list on iPhone automatically.
- **Data:** the vocabulary lives in `vokabeln.json` and loads into an observable store (`VokabelStore`), so every view updates when progress changes.
- **Persistence:** learned words, the mistakes list, test results and game records are saved between launches. Progress files store only word IDs, so they stay small and private.
- **Platform touches:** a custom About window and a smart window size on macOS, and native behavior on iPhone and iPad.
- **Size:** about 4,500 lines of Swift across 21 files.

### Project structure

| File | Purpose |
|---|---|
| `MyApp.swift`, `ContentView.swift`, `SplashView.swift` | App entry point, main layout and animated launch screen |
| `Vokabel.swift`, `VokabelStore.swift`, `vokabeln.json` | Vocabulary model, data store and word list |
| `KapitelView.swift`, `KapitelSchalter.swift` | Chapter view and chapter selection |
| `KarteikartenView.swift` | Flashcards |
| `VokabeltestView.swift`, `Testergebnis.swift`, `Urkunde.swift` | Vocabulary test, results and certificate |
| `SpielView.swift`, `MemorySpiel.swift`, `GalgenSpiel.swift`, `BlitzSpiel.swift` | Game settings and the three games |
| `Grammatik.swift`, `GrammatikView.swift` | Grammar tables and quizzes |
| `BestenlisteView.swift` | Leaderboard and statistics |
| `Lernstand.swift` | Progress export and import between devices |
| `Fenster.swift`, `UeberFenster.swift` | macOS window sizing and About window |

## How I worked with Claude Code

- I wrote the requirements in plain language and built features one at a time.
- I tested changes myself on the Mac and iPhone as I went.
- When something didn't feel right to use, I described the problem and iterated until it did.
- I kept a backup before larger changes, such as adding progress tracking, so I could roll back if needed.

## Running it

1. Clone the repository.
2. Open `Vokabeltrainer.xcodeproj` in a current version of Xcode.
3. Choose a Mac, iPhone or iPad destination and press Run.

## License

The source code is released under the [MIT License](LICENSE). The vocabulary list in `vokabeln.json` follows the *Ars Latina 2* textbook and is not covered by that license.

## Author

**Alex Hass**, Apple platform and Jamf engineer in Tacoma, Washington.
[LinkedIn](https://www.linkedin.com/in/alexhassit)
