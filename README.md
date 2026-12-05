# HireReady UI Upgrade Patch

This patch upgrades the visual design of the HireReady Flutter MVP.

## Replaced files
- lib/main.dart
- lib/screens/home_screen.dart
- lib/screens/practice_screen.dart
- lib/screens/feedback_screen.dart
- lib/screens/progress_screen.dart
- lib/screens/paywall_screen.dart
- lib/widgets/app_surfaces.dart
- lib/widgets/score_ring.dart

## What improved
- stronger premium visual identity
- gradient background and richer Material 3 theme
- cleaner information hierarchy
- richer hero section
- feature cards and section headers
- elevated practice, feedback, progress and paywall screens
- more polished chips, buttons and card surfaces

## How to apply
Copy the `lib/` files from this patch into your HireReady project and overwrite the existing files.
Then run:

```bash
flutter pub get
flutter run
```

## Firebase authentication + RevenueCat identity

This build uses Firebase Authentication so every HireReady user has a stable identity.
The Firebase UID is passed to RevenueCat with `Purchases.logIn(firebaseUid)`, keeping premium access tied to the correct signed-in account.

Before running, follow `FIREBASE_AUTH_SETUP.md` and place your Firebase `google-services.json` in `android/app/`.
