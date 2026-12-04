# Vokabeltrainer

A Latin vocabulary trainer for macOS, iPhone and iPad, written in Swift and SwiftUI.

I built it to help with my own Latin studies. It's the first app I've ever made: I'm an IT and Apple platform engineer, not a software developer, and I built it with Claude Code, describing what I wanted, reviewing and testing every change, and iterating until it worked the way I wanted on both the Mac and the iPhone. The interface is in German.

## What it does

- **Chapters:** vocabulary grouped by textbook chapter, with search and a "learned" status for each word.
- **Flashcards:** Latin on the front, German on the back. For verbs, the principal parts are hidden at first and revealed one by one.
- **Vocabulary test:** choose chapters and direction, answer the questions, and get a grade, a Latin verdict and a list of mistakes at the end. Wrong answers go to a mistakes list for review.
- **Games:** Memory (match Latin and German cards), Hangman, and a 60-second "Blitz" round with four answer choices.
- **Grammar:** conjugation and declension tables to study or fill in, plus quizzes on individual forms.
- **Leaderboard:** best results per test and game, with key stats and progress over time.
- **Progress sync:** learning progress can be exported as a small file and shared between devices.

## Tech

- Swift and SwiftUI, one codebase for macOS and iOS/iPadOS
- Vocabulary stored as JSON (`vokabeln.json`) and loaded into an observable store
- About 4,500 lines of Swift across 21 files
- Built with Xcode and Claude Code

## Running it

Open `Vokabeltrainer.xcodeproj` in Xcode, choose a Mac or iPhone destination, and run.
