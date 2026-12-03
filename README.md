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
2. The team's Firebase project is `smart-campus-345e4` on the free Spark plan. Email/password Authentication, Cloud Firestore and Realtime Database have been enabled.
3. Download `google-services.json` for the registered Android app `com.smartcampus.smart_campus` from the project's Firebase settings and put it in `android/app/`. The Google services Gradle plugin is already configured. Do not commit service-account private keys.
4. The rules in `firestore.rules` and `database.rules.json` have been deployed to the team's Firebase project. They allow each signed-in user to access their own profile and signed-in users to read announcements; announcements are maintained through the Firebase console.
5. Add an announcement in Realtime Database under `announcements` with an arbitrary child key and fields `title`, `body` and `timestamp` (use a numeric Unix timestamp for consistent ordering).
6. Run `flutter run` on an Android device or emulator. For a full offline demo, sign in while online first, add classes, then turn on airplane mode and reopen the app.

The schedule is stored on the device, not synchronized between devices. The same device may retain locally stored schedules after sign-out; entries are filtered by account ID. Firebase and API features require connectivity for fresh data.

## Verification

Run `flutter analyze` and `flutter test`. A real-device walkthrough must also check registration, sign-in persistence, editing the profile, real-time database updates, network errors, large text, and schedule add/edit/delete in airplane mode after Firebase is connected.

See [REPORT.md](REPORT.md) for implementation notes and remaining demonstration items.
