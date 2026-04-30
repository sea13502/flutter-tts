# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

This is a Flutter project targeting multiple platforms (Android, iOS, Linux, macOS, web, Windows).

## Common Commands

### Development
- `flutter run` - Run the app on connected device/emulator
- `flutter run -d chrome` - Run on web browser
- `flutter run -d windows` - Run on Windows desktop
- `flutter pub get` - Install dependencies
- `flutter pub upgrade` - Upgrade dependencies to latest compatible versions

### Build
- `flutter build apk` - Build Android APK
- `flutter build ios` - Build iOS app
- `flutter build web` - Build web app
- `flutter build windows` - Build Windows executable

### Code Quality
- `flutter analyze` - Run static analysis on the code
- `flutter test` - Run all tests
- `flutter test test/widget_test.dart` - Run a specific test file
- `dart fix --apply` - Apply automated fixes to code

### Hot Reload
When the app is running, use:
- `r` - Hot reload (preserves app state)
- `R` - Hot restart (resets app state)
- `q` - Quit

## Project Structure

- `lib/` - Application source code
  - `main.dart` - Entry point with `main()` function
- `test/` - Widget and unit tests
- `android/` - Android-specific configuration
- `ios/` - iOS-specific configuration
- `web/` - Web-specific configuration
- `windows/`, `linux/`, `macos/` - Desktop platform configurations

## Architecture Notes

The app uses Flutter's declarative UI framework:
- **Widgets** are the building blocks (Immutable, describe UI)
- **StatefulWidget** vs **StatelessWidget** - Use StatefulWidget for interactive components with mutable state
- **State management** - Currently using local `setState()`; consider provider, riverpod, or bloc for larger apps
- **Navigation** - Use `Navigator` API or router packages

Material Design is enabled via `uses-material-design: true` in pubspec.yaml.
