# Santa GPS Transmitter (Flutter)

Cross-platform native app source for the Pearl River Fire District 11 Santa Tracker. Android is the first test target; iOS uses the same Flutter app project and Apple's Core Location background mode.

## Location behavior

- Requests high-accuracy/navigation location with a 2-second requested interval and zero distance filter.
- Writes **every delivered GPS fix** to `/santa/current`, keeping the live marker as current as the device can supply.
- Appends route history to `/santa/history` when the device has moved at least 20 metres or 30 seconds have elapsed, matching the existing browser transmitter's history policy.
- Listens to `/santa/control/trackingEnabled` so Admin Control can request start/stop while the app is authenticated and running.
- Uses the existing Firebase project, authorized UIDs, and database paths.
- Android background mode uses a persistent foreground-service notification. iOS enables the Core Location background location mode.

The requested 2-second interval is a target, not a guarantee: the OS, GPS hardware, signal conditions, network, and battery policies determine when fixes are actually delivered. The app uploads each fix it receives. Expect higher battery and data use with high-accuracy, frequent updates. There is no safe way for an app to force GPS hardware to produce a fix at an exact fixed cadence.

## Required setup before the first build

This repository contains the Flutter application source and platform permission configuration. The generated Flutter/Gradle/Xcode runner scaffolding and platform Firebase registration files must be generated with the Flutter toolchain on a development computer; this environment does not have Flutter or Xcode installed, so an APK has not yet been compiled or device-tested.

1. Install Flutter 3.44 or newer, Android Studio, and the FlutterFire CLI. For iOS builds, use a Mac with Xcode.
2. Generate the standard Android/iOS runner folders in a temporary Flutter shell project:
   ```sh
   flutter create --platforms=android,ios --org org.sttammanyfire --project-name santa_gps_transmitter /tmp/santa_gps_shell
   ```
3. Copy the generated `android/` and `ios/` platform folders from `/tmp/santa_gps_shell` into this `transmitter_app/` folder. Keep the committed custom `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/org/sttammanyfire/santa_gps_transmitter/MainActivity.kt`, and `ios/Runner/Info.plist` files in place (restore those three files from this repository after copying the generated folders).
4. In Firebase Console for project `santa-tracker-c6acf`, register an **Android app** with package name `org.sttammanyfire.santa_gps_transmitter` and an **iOS app** with bundle identifier `org.sttammanyfire.santaGpsTransmitter`. The Firebase project must have Email/Password Authentication enabled and Realtime Database available.
5. From `transmitter_app/`, run:
   ```sh
   dart pub global activate flutterfire_cli
   flutterfire configure --project=santa-tracker-c6acf --platforms=android,ios
   flutter pub get
   ```
   This generates `lib/firebase_options.dart` with the native Android and iOS Firebase app IDs. Do not use the web app ID as a substitute for native platform registrations.
6. Confirm Firebase Realtime Database rules allow the signed-in transmitter UID to write under `/santa`. The app does not include a service-account key or bypass database rules.

## Android first-run setup and locked-screen test

1. Build and install a debug APK:
   ```sh
   flutter build apk --debug
   ```
   Install `build/app/outputs/flutter-apk/app-debug.apk` on the Samsung/Android test device.
2. Sign in using the existing authorized Firebase email/password account.
3. Grant precise location and notification permissions.
4. Allow background location (“Allow all the time”). On Android 11+, Android may require opening App Info → Permissions → Location and selecting “Allow all the time” manually.
5. Start tracking while the app is open. Confirm the persistent “Santa GPS is active” notification appears.
6. Set the app's Samsung battery setting to **Unrestricted** and ensure it is not placed in Sleeping or Deep sleeping apps. Keep mobile data enabled and connect the device to vehicle power.
7. With the phone outdoors and a clear view of the sky, lock the screen and move the device. Verify `/santa/current/updatedAt` continues advancing and the public tracker marker follows.

## iPhone support

The same Flutter app project uses the iOS background location mode and the iOS Always location permission. An iOS build and device test require macOS/Xcode, Apple signing, and a registered iOS Firebase app. iOS displays its system location-use indicator while background location is active.

## Important limits

- A 2-second requested interval cannot force a new GPS fix every 2 seconds; the operating system and device decide the actual delivery rate.
- Android foreground location services are intended for an ongoing, user-visible location session. The persistent notification is expected.
- iOS background location requires user authorization and Apple's Location Updates background mode. iOS may still manage delivery according to system conditions.
- Force-stop, force-quit, revoked permission, disabled location services, loss of GPS reception, or no network can interrupt live updates.
- The app's background mode keeps tracking while the app process is alive; it is not a way to bypass a user force-stop or operating-system termination.

## Existing website compatibility

No changes are required to the public map. The app writes the same `santa/current`, `santa/history`, and `santa/control/trackingEnabled` paths used by the existing transmitter.
