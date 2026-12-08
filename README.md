# Santa Tracker — Pearl River Fire District 11

A static HTML Santa map and private phone GPS transmitter using OpenStreetMap, Leaflet, Firebase Authentication, and Firebase Realtime Database.

## Files
- `index.html` — public live map and traveled route
- `phone.html` — private GPS transmitter with Firebase email/password sign-in
- `admin.html` — private route administration page for clearing live tracks and creating/deleting scheduled routes
- `config.js` — Firebase web app configuration and authorized tracking UID

## Firebase setup
1. Create a Firebase Realtime Database.
2. Enable Email/Password under Authentication → Sign-in method.
3. Create the dedicated tracking user.
4. In Realtime Database → Rules, publish:

```json
{
  "rules": {
    "santa": {
      ".read": true,
      ".write": "auth != null && auth.uid === 'lJ7TrZpzC1Mh33jGtoq0lfDlMsr2'"
    }
  }
}
```

5. Ensure `config.js` contains the correct Firebase Web app configuration and the authorized user's UID.

The public map reads `/santa/current`, `/santa/history`, and `/santa/plannedTracks`. The phone page writes the current location and appends route points. The admin page signs in with Firebase Authentication and checks the authorized UID before showing controls. It creates scheduled routes under `/santa/plannedTracks`, and can erase `/santa/history` or both `/santa/history` and `/santa/current`. The Firebase web API key is a client identifier, not an admin credential. Do not place service-account keys or passwords in this repository.

## GitHub Pages
In the GitHub repository, open Settings → Pages. Under Build and deployment, choose Deploy from a branch, select `main` and `/(root)`, then Save.

After publishing:
- Public map: https://mookiemoo1103.github.io/santa-tracker/
- Private phone transmitter: https://mookiemoo1103.github.io/santa-tracker/phone.html
- Private admin page: https://mookiemoo1103.github.io/santa-tracker/admin.html

Open the phone URL on the authorized phone, sign in, tap START SANTA TRACKING, and allow location access. Keep the page open in the foreground and keep the phone awake. Mobile browsers may pause location updates when the page is backgrounded or the screen locks.

## Notes
- The map starts centered on Pearl River, Louisiana, and recenters when the first GPS location arrives.
- OpenStreetMap tile usage is subject to the OpenStreetMap tile usage policy.
- The live route history is retained in Firebase until manually cleared from the admin page. Administrators can create dated and timed planned routes by clicking points on the admin map. Public visitors can choose a date and scheduled route on the main tracker to view the planned path in gold. Scheduled routes are stored separately from the live GPS history.

## Native GPS transmitter app

A cross-platform Flutter transmitter is being developed in `transmitter_app/`. It requests high-accuracy location on a 2-second target interval, uploads every delivered fix to `/santa/current`, preserves the existing route-history policy, and uses Android foreground location mode / iOS background location mode. See [transmitter_app/README.md](transmitter_app/README.md) for Firebase native app registration, build setup, Android locked-screen testing, and platform limitations. The source is committed, but a signed/compiled APK and physical-device test are still pending Flutter/Firebase native setup.
