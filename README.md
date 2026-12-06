# FlashMind

Offline-first flashcard learning app built with Flutter for Android, Windows, and Web.

## Features
- Create decks and flashcards
- Active recall study sessions
- Again / Know it review ratings
- Local persistence with SharedPreferences
- Material 3 light/dark themes

## Build
```bash
flutter create --platforms=android,web,windows .
flutter pub get
flutter run
```

Pushes to main trigger GitHub Actions builds. Download Android APK, Windows release, and Web output from workflow artifacts.

All study data stays locally on the user's device/browser. No account or cloud sync is required.


Initial cross-platform Flutter scaffold committed. Build artifacts are produced by GitHub Actions.
