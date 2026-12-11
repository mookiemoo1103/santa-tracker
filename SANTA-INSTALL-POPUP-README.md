# Pearl River Santa Tracker — Wix home-screen shortcut popup

This popup is intended for the Wix page at https://www.pearlriverfire.org/santa.
It does not modify the public tracker, map, routes, GPS transmitter, or admin console.

## Original image assets

The Wix embed references the original popup graphic at:

- https://mookiemoo1103.github.io/santa-tracker/assets/santa-tracker-install-popup.png

The original app icon remains in the repository at:

- assets/santa-tracker-app-icon.png

The popup artwork is displayed as supplied; transparent button hotspots sit over the printed buttons.

## Install on Wix

1. Open the repository file `WIX-SANTA-INSTALL-EMBED.txt`.
2. Copy its complete contents.
3. In Wix Dashboard, open Settings → Custom Code → Add Custom Code.
4. Replace the previous Santa install popup code with the new contents.
5. Choose **Body - end**, select only the Santa page (`/santa`), and set it to load once.
6. Publish the Wix site.

The new code runs directly on the Wix page. It does not open or embed a GitHub-hosted installation webpage. GitHub is used only to serve the original popup image asset; the visitor remains on the Wix Santa Tracker URL.

## What visitors see

- The existing popup artwork and transparent button hotspots.
- Android instructions to use the current browser's Add to Home screen / Create shortcut command.
- iPhone/iPad instructions to use Safari Share → Add to Home Screen.
- The shortcut is created from the Wix page itself, so its destination is https://www.pearlriverfire.org/santa.

## Platform limitation

A normal website cannot programmatically create a home-screen shortcut or force the browser's native Add to Home Screen menu to open. The browser/operating system controls that action. This implementation keeps the user on the Wix domain and guides them through the browser's own shortcut feature. Browser menus and wording vary by device.
