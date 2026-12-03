# Smart Campus — Project Report

## Introduction
Smart Campus brings student profiles, campus announcements, an offline class schedule and current weather into a Flutter application.

## Implementation and technology choices

1. **Flutter UI and navigation:** Material 3 screens provide authentication, home, schedule, campus information and profile. Bottom navigation switches between the main screens. Flutter provides a consistent cross-platform UI and scrollable layouts.
2. **Firebase Authentication:** Email/password authentication supplies account creation, sign-in, sign-out and persisted sessions. Error messages map common Firebase failures to readable text. Firebase Authentication handles credential storage and authentication state.
3. **Cloud Firestore:** Each `users/{uid}` document contains `name`, `email`, `photoUrl` and `createdAt`. Users can edit name and photo URL; initials provide an image fallback. Firestore supplies structured profile documents and offline caching. Rules restrict each profile to its owner. Images are linked by URL rather than uploaded to Firebase Storage.
4. **Firebase Realtime Database:** `announcements` is observed as a stream, so additions, edits and removals are reflected without a manual refresh. Rules permit authenticated reads; updates are made via the Firebase console.
5. **Hive and SharedPreferences:** Schedule entries contain course, day, time, room and owner ID, and are stored locally in Hive so CRUD operations do not need a network connection. SharedPreferences persists dark mode. Hive suits structured local records; SharedPreferences suits a small setting.
6. **REST API:** Open-Meteo provides current temperature and wind without an API key. The `http` package fetches JSON into a `Weather` model. The UI handles loading and errors. Cairo is a configurable example location, not a claim about the campus location.

## Demonstration and screenshots
Firebase setup and real-device validation are still required. Capture screenshots of the actual working application after configuration: sign-in, home announcements, schedule, weather and profile. Confirm offline schedule CRUD in airplane mode and show an announcement changing live. Do not represent these checks as completed until they have actually been performed.
