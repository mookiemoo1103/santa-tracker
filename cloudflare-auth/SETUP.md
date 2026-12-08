# Santa Tracker password-only authentication (Cloudflare Worker)

This backend is designed to keep the existing Firebase Realtime Database authorization in place while replacing the email/password form on the Admin and GPS Transmitter pages with one shared password prompt.

## Important safety notes

- No password or service-account private key is stored in this repository.
- Do not add either secret to GitHub, website JavaScript, or a public file.
- Keep the existing Firebase Authentication users and Realtime Database rules until the new login is deployed and tested.
- This Worker signs a short-lived Firebase custom token for the existing authorized Firebase UID. The website exchanges it with Firebase Auth; the existing database rules continue to see that authorized UID.
- The custom token expires after five minutes. Firebase then issues its normal authenticated session.

## 1. Create a Cloudflare Worker

1. Sign in to Cloudflare and open **Workers & Pages**.
2. Create a Worker named `santa-tracker-auth`.
3. Replace its starter code with the contents of `worker.js` from this folder and deploy it.
4. Open the Worker settings and add these two values under **Settings → Variables and Secrets** as **Secrets** (not plain-text variables):
   - `SANTA_PASSWORD`: the shared password you selected.
   - `FIREBASE_SERVICE_ACCOUNT_JSON`: the complete JSON key file for a service account in Firebase project `santa-tracker-c6acf`.

## 2. Create the Firebase service-account key

1. Open Firebase Console → project `santa-tracker-c6acf` → **Project settings → Service accounts**.
2. Generate a new private key for the Firebase Admin SDK and download the JSON file.
3. Paste the entire JSON file contents into the Cloudflare Worker secret named `FIREBASE_SERVICE_ACCOUNT_JSON`.
4. Never upload this JSON file to GitHub or send it in chat. Keep the downloaded file somewhere private; delete the local copy after confirming the Worker works if you do not need it.

The Worker checks the project ID before signing. It uses the existing authorized Firebase UID already present in `config.js`; do not change Firebase Realtime Database rules or delete the existing Firebase users during setup.

## 3. Verify the Worker

After deployment, the Worker URL will look like:

`https://santa-tracker-auth.<your-cloudflare-subdomain>.workers.dev`

The login endpoint is that URL plus `/login`. Keep the URL handy. The Admin and Transmitter pages are not switched over yet; they will remain on the current Firebase email/password login until the Worker is configured and its endpoint is known.

## 4. Final website switch

Once the Worker is deployed and the endpoint is provided, the Admin and Transmitter login forms can be changed to request a Firebase custom token from `/login` and call Firebase `signInWithCustomToken()`. The existing admin tools, GPS controls, route editor, photo review, and transmitter diagnostics will remain intact.

## Free-plan note

Cloudflare Workers has a free tier. Firebase Cloud Functions are not used by this design, so this does not require moving the Firebase project to the Blaze billing plan. Cloudflare's free-tier quotas and terms can change; check your account's current limits before deployment.
