# HireReady Firebase Authentication Setup

HireReady now requires authentication before users can access the core app.

## Identity architecture

Firebase Auth user UID -> RevenueCat App User ID

When the user signs in, HireReady calls `Purchases.logIn(firebaseUid)`.
It also sends the user's email, display name, and a `firebase_uid` customer attribute to RevenueCat.

## 1. Create or select a Firebase project

Open Firebase Console and create/select the HireReady project.

## 2. Add the Android app

Use this exact package name:

`com.mpkcomteck.hireready`

Download `google-services.json` and put it here:

`android/app/google-services.json`

Do not rename the file.

## 3. Enable Email/Password authentication

Firebase Console -> Authentication -> Sign-in method -> Email/Password -> Enable

The current HireReady build includes:
- account registration
- full name
- email/password sign in
- password reset
- sign out

## 4. RevenueCat

Keep the entitlement identifier exactly:

`pro`

Run with your RevenueCat public Test Store key:

`flutter run --dart-define=REVENUECAT_API_KEY=YOUR_PUBLIC_TEST_STORE_KEY`

Do not put a RevenueCat secret key in the Flutter app.

## 5. Verify identity mapping

Create an account and open HireReady -> Account.

You will see:
- Firebase UID
- RevenueCat App User ID
- `pro` entitlement state

Firebase UID and RevenueCat App User ID should match exactly.

Then purchase your Test Store monthly package. The account screen should show:

`pro — active`

You can also search that Firebase UID in RevenueCat Customers.

## 6. Build commands

From the project root:

`flutter clean`

`flutter pub get`

`flutter run --dart-define=REVENUECAT_API_KEY=YOUR_PUBLIC_TEST_STORE_KEY`
