# UniPath — Project Report

## Introduction

UniPath is a Flutter mobile app that brings several student services together. It includes an account, a personal profile, campus announcements, a class schedule, and weather information.

## App screens and navigation

The app includes screens for sign-in and registration, home, schedule, campus information, and profile. A bottom navigation bar connects the main screens. Flutter and Material Design were used to build the interface.

## Accounts with Firebase Authentication

The app uses Firebase Authentication for email and password accounts. The code includes registration, sign-in, sign-out, and messages for common errors. Firebase Authentication keeps the sign-in session between app restarts.

## Profiles with Cloud Firestore

When a user registers, the app creates a document in the `users` collection using the user's ID. The document contains the name, email, photo URL, and account creation date. The profile screen lets the user edit the name and photo URL. If a picture is missing or cannot load, the app shows the user's initials.

Firestore stores the profile as a document. Its security rules allow each signed-in user to read and change only their own profile. Profile pictures are displayed from links, so Firebase Storage is not needed.

## Announcements with Firebase Realtime Database

Announcements are saved in Realtime Database with a title, body, and timestamp. The app listens for changes and updates the list automatically. Signed-in users can read announcements; the team can manage them from the Firebase console. A sample announcement was added for demonstration.

Realtime Database was chosen because it can send updates to the app as the data changes.

## Courses, schedule, and settings

The app has 12 computing courses with an instructor, room, day, time, and credit hours. Ten courses are worth three hours each and two are worth two hours each. Students can select courses for a personal schedule, with a limit of 17 credit hours. Hive saves selections on the device. Students can also send a request for a course to be opened; requests are saved in their Firestore profile.

The app uses SharedPreferences to save the dark mode setting.

## Weather information

The app uses the `http` package to request current weather from the public Open-Meteo API. The JSON response is converted into a Dart `Weather` model. The screen shows a loading indicator while the request is running and an error message if it fails. The current example uses Cairo's coordinates.

Open-Meteo was chosen because it provides current weather data without requiring an API key.

## Checks completed

The Flutter code passed `flutter analyze`. Two automated tests passed: one checks the weather model, and one checks the Firebase setup screen. A debug APK for the Android emulator was built successfully.

A debug APK for Android phones was built successfully. The app opened on an Android emulator, and the sign-in and account creation screens were displayed.
