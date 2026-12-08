# Santa GPS Transmitter (Flutter)

Cross-platform native app source for the Pearl River Fire District 11 Santa Tracker. Android is the first test target; iOS uses the same Flutter app project and Apple's Core Location background mode.

## Location behavior

- Requests high-accuracy/navigation location with a 2-second requested interval and zero distance filter.
- Writes **every delivered GPS fix** to `/santa/current`.
- Appends route history to `/santa/history` when the device has moved at least 20 metres or 30 seconds have elapsed, matching the existing browser transmitter's history policy.
- Listens to `/santa/control/trackingEnabled` so Admin Control can request start/stop while the app is authenticated and running.
- Uses the existing Firebase project, authorized UIDs, and database paths.
- Android background mode uses a persistent foreground-service notification. iOS enables the Core Location background location mode.

The requested 2-second interval is a target, not a guarantee: the OS, GPS hardware, signal conditions, network, and battery policies determine when fixes are actually delivered. The app uploads each fix it receives. Expect higher battery and data use with high-accuracy, frequent updates.

## Build prerequisites

Install Flutter 3.44 or newer and Android Studio. From this directory:

```sh
flutter pub get
flutter run
```

For Android release APK:

```sh
flutter build apk --release
```

For iOS, use macOS with Xcode, open the generated iOS project, confirm the Location background mode capability and signing team, then:

```sh
flutter build ios --release
```

## Android first-run setup

1. Sign in using the existing authorized Firebase email/password account.
2. Grant precise location and notification permissions.
3. Allow background location (“Allow all the time”). On Android 11+, Android may require opening App Info → Permissions → Location and selecting “Allow all the time” manually.
4. Start tracking while the app is open. Confirm the persistent “Santa GPS is active” notification appears.
5. Lock the phone and move it outdoors with a clear view of the sky. Check the public tracker and Firebase `/santa/current/updatedAt`.

For Samsung devices, set Battery to Unrestricted for this app and ensure it is not placed in Sleeping or Deep sleeping apps. Keep mobile data enabled. A vehicle power source is recommended for the event.

## Important limits

- A 2-second requested interval cannot force a new GPS fix every 2 seconds; the operating system and device decide the actual delivery rate.
- Android foreground location services are intended for an ongoing, user-visible location session. The persistent notification is expected.
- iOS background location requires user authorization and Apple's Location Updates background mode. iOS may still manage delivery according to system conditions.
- Force-stop, force-quit, revoked permission, disabled location services, loss of GPS reception, or no network can interrupt live updates.
- Firebase rules must permit the signed-in transmitter UID to write under `/santa`. The app deliberately does not embed a service-account key or bypass Firebase security rules.

## Existing website compatibility

No changes are required to the public map. The app writes the same `santa/current`, `santa/history`, and `santa/control/trackingEnabled` paths used by the existing transmitter.
