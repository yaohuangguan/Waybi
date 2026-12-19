# App Store download guidance

The download section sits directly under the homepage hero, so the store
buttons are the first thing after the headline. The header "Get the app"
button, the footer link and the Chinese page all point to `#download`. When
Waybi's listing is live, the hero's main button opens the App Store directly.

The section has two app cards:

- **Waybi: NZ Camera Navigation**. Set `VITE_APP_STORE_URL`.
- **Waybi & Friends**, the standalone companion game. Set
  `VITE_FRIENDS_APP_STORE_URL`. Until that is set, the card says the
  standalone app is coming soon and that Friends can be played inside Waybi
  under Me → Waybi & Friends.

Each variable must be an HTTPS `apps.apple.com` URL with the actual `id...`
path. Rebuild and deploy the website after setting it. Until a valid URL is
set, the matching card shows an honest Coming soon state with a disabled
button; no placeholder listing is used. The browser map and dashboard remain
reachable at their own routes.

The static Chinese homepage (`apps/web/public/zh/index.html`) is hand-written.
Once a listing is live, update its `#download` text and add the store link by
hand.

Positioning and store copy: [NZ camera navigation positioning](positioning-nz-camera-navigation.md).
