# Smart Campus

An Android-first Flutter application for campus announcements, a locally stored class schedule, current weather, and a student profile. This repository is a project in progress: Firebase must be configured before the app can run beyond the setup screen.

## Features

- Email/password registration, sign-in, sign-out and persistent authentication with Firebase Authentication.
- Firestore profile with name, email, photo URL and creation date; broken or missing photos fall back to initials.
- Live campus announcements from Firebase Realtime Database.
- Add, edit and delete classes offline using Hive, separated by user ID.
- Persistent dark-mode preference using SharedPreferences.
- Current weather from Open-Meteo using HTTP and a Dart model. The location is currently Cairo as an example; change the coordinates in `CampusScreen` for your campus.

## Setup

1. Install Flutter and Android tooling, then run `flutter pub get`.
2. Create a Firebase project on the free Spark plan. Enable **Email/Password** in Authentication, create a Cloud Firestore database and a Realtime Database.
3. Register an Android app with application ID `com.smartcampus.smart_campus`. Follow Firebase's Android setup to add `android/app/google-services.json` and the Google services Gradle plugin, so `Firebase.initializeApp()` can load the default Android configuration. Alternatively use FlutterFire CLI (`flutterfire configure`) and update initialization to pass the generated `DefaultFirebaseOptions.currentPlatform`. Do not commit service-account private keys.
4. Deploy the rules in `firestore.rules` and `database.rules.json`. These allow each signed-in user to access their own profile and signed-in users to read announcements; announcements are maintained through the Firebase console.
5. Add an announcement in Realtime Database under `announcements` with an arbitrary child key and fields `title`, `body` and `timestamp` (use a numeric Unix timestamp for consistent ordering).
6. Run `flutter run` on an Android device or emulator. For a full offline demo, sign in while online first, add classes, then turn on airplane mode and reopen the app.

The schedule is stored on the device, not synchronized between devices. The same device may retain locally stored schedules after sign-out; entries are filtered by account ID. Firebase and API features require connectivity for fresh data.

## Verification

Run `flutter analyze` and `flutter test`. A real-device walkthrough must also check registration, sign-in persistence, editing the profile, real-time database updates, network errors, large text, and schedule add/edit/delete in airplane mode after Firebase is connected.

See [REPORT.md](REPORT.md) for implementation notes and remaining demonstration items.
