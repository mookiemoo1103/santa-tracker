# Free Pearl River Santa Tracker PWA

This is a separate installable app shell. It does not modify the existing root tracker HTML, GPS transmitter, routes, or admin console.

## Files
- `manifest.webmanifest`: app name, launch page, display mode, and original uploaded icon.
- `install.html`: install landing page; uses the browser's native `beforeinstallprompt` event where supported, with iOS and browser-menu guidance as fallback.
- `index.html`: installed app window, which loads the Wix Santa Tracker page at https://www.pearlriverfire.org/santa.
- `sw.js`: service worker for the PWA shell and local static assets.

## Important
GitHub Pages must be enabled for the repository's `main` branch and root folder. After publishing, test:
- https://mookiemoo1103.github.io/santa-tracker/pwa/install.html
- https://mookiemoo1103.github.io/santa-tracker/pwa/

The Wix page is displayed in an iframe inside the installed app. If Wix sends anti-framing security headers, the embedded view may be blocked; in that case the app page includes an "Open Santa Tracker Website" link, but a true full-screen Wix-origin PWA would require PWA files served from the Wix origin or a domain/proxy configuration Wix permits.

## From the Wix popup
The custom popup's ADD TO HOME SCREEN button should open the top-level GitHub Pages install page in a new browser tab. The native prompt can only be triggered from that top-level install page, not reliably from the cross-origin iframe embedded in Wix.

## Icon
Uses the original square uploaded image at `../assets/santa-tracker-app-icon.png`. No icon artwork is recreated or altered.
