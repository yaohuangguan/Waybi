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

### Plus launch price

The website shows the Plus price as NZ$19.99. For the two-week NZ$9.99 launch
price, set `VITE_PLUS_LAUNCH_PRICE_UNTIL` to the last day of the launch price
as a New Zealand date (`YYYY-MM-DD`) and redeploy. While that date has not
passed in New Zealand, and only once `VITE_APP_STORE_URL` is set, the site
shows NZ$9.99 and a "Launch price NZ$9.99 until …, then NZ$19.99" badge. The
day after, it goes back to NZ$19.99 by itself; no redeploy is needed. Keep the
App Store price schedule covering the same dates (see [billing](billing.md)).

### Family Sharing

Family Sharing for Plus is turned on on day 15, the first day back at
NZ$19.99, not at launch. Set `VITE_PLUS_FAMILY_SHARING_FROM` to that day as a
New Zealand date (`YYYY-MM-DD`); it can be set ahead of time together with
`VITE_PLUS_LAUNCH_PRICE_UNTIL`. From that date in New Zealand, and only once
`VITE_APP_STORE_URL` is set, the FAQ and the Waybi download card say Family
Sharing is included. Before it, or when it is unset, the site does not mention
Family Sharing. Turn it on in App Store Connect the same day (see
[billing](billing.md)); Apple does not let it be turned off again.

The static Chinese homepage (`apps/web/public/zh/index.html`) is hand-written.
Once a listing is live, update its `#download` text and add the store link by
hand.

Positioning and store copy: [NZ camera navigation positioning](positioning-nz-camera-navigation.md).
