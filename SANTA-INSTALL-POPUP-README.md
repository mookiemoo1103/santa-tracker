# Pearl River Santa Tracker — Wix install popup

This is a separate overlay for the Wix page at https://www.pearlriverfire.org/santa.
It does not modify the public tracker, map, routes, GPS transmitter, or admin console.

## Required image assets

Upload the two original images supplied for this project to the repository's `assets/` folder using these exact names:

- `assets/santa-tracker-app-icon.png` — original square Santa/map-pin app icon.
- `assets/santa-tracker-install-popup.png` — original portrait "Follow Santa!" popup artwork.

The popup uses the portrait image as supplied. The two button hit areas are transparent clickable layers positioned over the printed buttons. The image itself is not edited.

## Publish

GitHub Pages should be enabled for the `main` branch and repository root. The popup page will be:

https://mookiemoo1103.github.io/santa-tracker/install-popup.html

## Add it to Wix

In Wix Dashboard, open Settings → Custom Code → Add Custom Code.
Paste the contents of `WIX-SANTA-INSTALL-EMBED.txt`.
Choose Body - end, select only the Santa page (/santa), and set the code to load once.
Publish the Wix site.

The overlay displays once per browser. "Maybe Later" closes it and stores a dismissal flag. The Add to Home Screen hotspot shows device-specific steps and a link to open the Santa page in a browser.

## Important platform limitation

The GitHub-hosted overlay can display the popup over Wix, but it cannot make the Wix domain itself a fully installable PWA. iPhone visitors use Safari's Share → Add to Home Screen. Android visitors use Chrome's Add to Home screen / Install app menu. A true automatic Android install prompt for the Wix domain requires a manifest and service worker served from the Wix origin.
