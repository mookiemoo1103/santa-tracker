# Santa Tracker private media API (Cloudflare Workers + R2)

This service keeps Firebase Authentication for the existing admin login, while moving media bytes to a private Cloudflare R2 bucket.

## 1. Create the private R2 bucket

In Cloudflare Dashboard, open **R2 Object Storage** and create a bucket named:

`santa-tracker-media`

Do not enable public access or attach a public custom domain. The Worker accesses the bucket through its private R2 binding.

## 2. Deploy the Worker

From the repository root, install Wrangler and authenticate:

```sh
npx wrangler login
npx wrangler deploy --config workers/media-api/wrangler.toml
```

If deploying from the Worker directory instead:

```sh
cd workers/media-api
npx wrangler deploy
```

The Worker uses the R2 binding in `wrangler.toml`. The Firebase web API key and the allowed admin UID are public project identifiers, not service-account secrets. Admin routes validate the Firebase ID token with Firebase Identity Toolkit and require the configured UID.

After deploy, Cloudflare displays a URL similar to:

`https://santa-tracker-media-api.<your-account-subdomain>.workers.dev`

## 3. Connect the public site and admin page

Open `config.js` in GitHub and set:

```js
window.SANTA_MEDIA_WORKER_URL = "https://santa-tracker-media-api.<your-account-subdomain>.workers.dev";
```

Commit the change. The public form sends each selected image/video directly to the Worker. The Worker stores files in private R2. The admin page uses the existing Firebase sign-in to list, preview, open, and delete submissions. No Firebase Storage bucket or Blaze upgrade is needed.

## Security and limits

- Public endpoint only accepts image/video uploads up to 100 MB per file.
- R2 bucket is private; there is no public object URL.
- Admin listing, viewing, and deletion require a valid Firebase ID token for the configured admin UID.
- CORS is restricted to the GitHub Pages site origin.
- Keep the R2 bucket private and never place R2 API secrets in browser code or this repository.

The public site and admin page cannot successfully use media features until the Worker is deployed and `SANTA_MEDIA_WORKER_URL` is set in `config.js`.
