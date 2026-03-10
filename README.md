# FinWise App

FinWise is a Flutter personal finance app focused on expense tracking, budgeting, analytics, receipt OCR, and user account management.

## What this project includes

- Firebase authentication and user-backed data storage
- Expense tracking flows with dashboard and analytics screens
- Receipt OCR pipeline (Google ML Kit text recognition)
- Notification and monthly reset services
- Modular architecture with screens, providers, services, and reusable widgets

## Tech stack

- Flutter + Dart (SDK constraint: `>=3.3.0 <4.0.0`)
- Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`, `firebase_analytics`, `firebase_crashlytics`)
- State management with `provider`
- Charts with `fl_chart`

## Quick start (new developer setup)

### 1) Prerequisites

- Install Flutter SDK and verify with `flutter doctor`
- Install Android Studio (or your preferred IDE) with Android SDK
- Install Firebase CLI and FlutterFire CLI if you need your own Firebase project

### 2) Clone and install dependencies

```bash
git clone https://github.com/261936230-arch/finwise.git
cd finwise
flutter pub get
```

### 3) Configure Firebase

This app requires Firebase configuration to run correctly.

For Android:

- Add your `google-services.json` to `android/app/`

If you are using your own Firebase project:

```bash
flutterfire configure
```

This command regenerates `lib/firebase_options.dart` and platform config as needed.

### 4) Run the app

```bash
flutter run
```

## Run quality checks

```bash
flutter analyze
flutter test
```

## Project structure

```text
lib/
	models/        # Domain/data models
	providers/     # App state and presentation logic
	screens/       # UI screens
	services/      # Firebase/auth/notifications/business services
	utils/         # Utility functions/helpers
	widgets/       # Reusable widgets
	main.dart      # App entrypoint
```

## Development workflow

- Create a branch from `main`
- Keep commits focused and descriptive
- Run `flutter analyze` and `flutter test` before opening PRs

See `CONTRIBUTING.md` for full contribution steps.

## Troubleshooting

- If Firebase initialization fails, verify `google-services.json` placement and package IDs
- If plugin build issues occur, run:

```bash
flutter clean
flutter pub get
```

## License

No license file is currently defined for this repository.
