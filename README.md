# UniPath

UniPath is a Flutter app that brings useful student services into one place. It includes a class schedule, campus announcements, weather information, and a personal profile.

## What is in the app?

- **Account:** Sign up, sign in, and sign out with an email and password.
- **Profile:** View and edit your name and profile picture link. If the picture does not load, the app shows your initials.
- **Courses and schedule:** Choose from 12 computing courses. Each course shows its credit hours, instructor, time, and room. You can select up to 17 credit hours. Selected courses are saved on the device and shown in your schedule.
- **Course requests:** Send the name of a course you would like to see opened. The request is saved in your Firestore profile and does not register you for the course.
- **Announcements:** See campus updates from Firebase in a list that refreshes automatically.
- **Weather:** See the current temperature and wind speed from Open-Meteo. The example location is Cairo.
- **Dark mode:** Choose light or dark mode. The app saves your choice.

The schedule stays on the device and is not shared between devices. Sign in online first so your account is available when you use the app offline.

## Tools used

| Tool | What we use it for |
| --- | --- |
| Flutter | Building the app screens and navigation |
| Firebase Authentication | Managing accounts and sign-in |
| Cloud Firestore | Saving profile information |
| Firebase Realtime Database | Showing announcements as they change |
| Hive | Saving the class schedule on the device |
| SharedPreferences | Saving the dark mode setting |
| Open-Meteo and HTTP | Getting current weather information |

## How to run the app

1. Install Flutter and the Android SDK on your computer.
2. Clone this repository and open the project folder.
3. Run `flutter pub get` to install the packages.
4. Get the `google-services.json` file for the team's Firebase project, `smart-campus-345e4`, from a project owner. Put it inside the `android/app/` folder. The file is not included in this public repository.
5. Start an Android emulator or connect an Android phone, then run `flutter run`.

The registered Android package name is `com.smartcampus.smart_campus`. Firebase Authentication, Firestore, and Realtime Database are enabled in the team's Firebase project.

## Announcements

Announcements can be added from the Firebase console. In Realtime Database, add each announcement under `announcements` with a `title`, `body`, and `timestamp`. The project rules allow signed-in users to read announcements. Only a project administrator can change them from the console.

## Project report

See [REPORT.md](REPORT.md) for more details about the app and how it was built.
