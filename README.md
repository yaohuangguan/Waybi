<p align="center">
  <img src="apps/web/public/brand/waybi-lockup.svg" width="360" alt="Waybi — A clearer journey" />
</p>

<p align="center">
  <strong>New Zealand smart camera navigation.</strong><br />
  Free turn-by-turn navigation with official NZTA speed, average-speed and red-light cameras and Auckland bus-lane warnings. Plus is a one-time unlock.
</p>

<p align="center">
  <a href="https://waybi.co/">Live web app</a>
  ·
  <a href="packages/contracts/openapi.yaml">OpenAPI contract</a>
  ·
  <a href="LICENSE">Noncommercial license</a>
  ·
  <a href="#development">Development</a>
</p>

# Waybi

Waybi is NZ smart camera navigation: a navigation app built specifically around driving in New Zealand, positioned and sold on its official camera and bus-lane awareness (see [positioning](docs/positioning-nz-camera-navigation.md)). It combines turn-by-turn navigation with NZTA road intelligence, safety-camera awareness, parking discovery, commute monitoring and a compact driving UI designed to keep the information that matters visible without covering the map.

The project ships as both a **Flutter mobile app** and an installable **Vite PWA**, backed by a **Cloudflare Worker**. Mobile supports both **Google Maps** and **Waybi Map (OpenFreeMap/OSM)** as map/search/routing providers while keeping provider data boundaries explicit.

## What Waybi does

| Area | Current experience |
| --- | --- |
| Navigation | Traffic-aware driving routes, rerouting, voice guidance, lane guidance, ETA, speed and compact navigation overlays |
| Map providers | Google Maps and free Waybi Map on mobile, with provider-aware search, routing and content handling |
| Journey Brief | One pre-trip summary for ETA, traffic/delay, matched cameras, parking context and route rationale |
| Safety cameras | NZTA fixed-camera data, route matching, map visibility and high-confidence approach alerts |
| Trips | Home / Work shortcuts, recent destinations, route history and stable commute monitoring |
| Route Watch | Watches fixed **Home → Work** and **Work → Home** corridors against official NZTA road events |
| Parking | Nearby parking discovery, Auckland Transport data where available, drive-to-parking and walking continuation |
| Web / PWA | Search, routing, camera awareness and Cloudflare-hosted full-stack web experience |
| Accounts | Unified mobile email-code, Google and iOS Apple sign-in; SendPulse with Resend fallback for email codes. See [account setup](docs/account-sign-in.md). |
| Cost control | Provider usage telemetry and Cost Guard aggregation for Google usage and legacy provider records |

## Free navigation, one-time Plus unlock

Waybi deliberately does **not** put basic navigation behind a paywall, and Plus is **not a subscription**: it is a one-time App Store purchase with a 7-day free trial.

### Free

- Maps and place search
- Route planning and turn-by-turn navigation
- Automatic NZTA safety-camera data updates
- Cameras on the map, plus matched camera counts in the Journey Brief
- Journey Brief
- Parking discovery and park-then-walk flow
- Core Trips and destination history

### Waybi Plus (one-time unlock)

- **Camera alerts** — spoken and on-screen approach alerts for spot-speed, red-light, average-speed and bus-lane cameras on the route
- **Bus-lane warnings** — heads-up before an active bus/transit lane on the route, including left turns that use one
- **My navigation voice** — record turn, distance, camera and arrival phrases in your own voice (English and Chinese). Recordings stay on the device; anything not recorded (road names, other distances) uses the standard voice, and guidance falls back to the standard voice if a clip is missing, unplayable or the trial ends
- **Arrival Assistant**, **remembered parked car**, **poor-signal cache**, **Trip Intelligence** and **manual NZTA camera sync**

Price: **NZ$19.99**, paid once (`co.waybi.ios.unlock`). The free trial is a NZ$0 non-consumable named "7-day Trial" (`co.waybi.ios.unlock.trial7`); its App Store purchase date starts the trial, so reinstalling or restoring cannot reset it. The app shows Apple's localized price when the store is available.

Plus is designed so that a purchase does not depend on the Waybi server staying up:

- StoreKit 2 verifies the purchase on the device, and **Restore purchases** reads the current App Store entitlements. No Waybi account is required to buy.
- The unlock and trial dates are cached on the device, so Plus keeps working offline.
- Every Plus feature runs on the device. Camera and bus-lane data are small cached snapshots; when the server is unreachable, the last saved data keeps working.

**Route Watch / Smart Commute** needs the Waybi server (a 15-minute Cloudflare cron), so it is **not** part of the one-time unlock. It stays available only to existing server-side Plus accounts (manual grants and the App Review demo account), and those accounts also count as unlocked.

Stripe Checkout and Customer Portal backend APIs are retained for a future website channel. See [billing setup](docs/billing.md) for product IDs, server secrets, migrations and validation steps.

## Journey Brief

Before starting a route, Waybi condenses the most useful decision information into one compact card:

- expected arrival time
- current traffic condition or traffic delay
- route distance
- matched safety-camera count
- nearby / selected parking context
- why the selected route is recommended

Detailed traffic, route options and parking controls remain available underneath instead of competing for attention at the top of the sheet.

## Route Watch

Route Watch monitors a **stable commute**, not a route anchored to wherever the phone happened to be when monitoring was enabled.

Once Home and Work are configured, Waybi can maintain two independent watches:

- **Home → Work**
- **Work → Home**

When a watch is created or refreshed, Waybi stores a sampled route corridor, baseline ETA/distance and route provider. Route geometry expires after **29 days** so stale geometry is not monitored indefinitely.

A Cloudflare cron evaluates active, non-expired watches every **15 minutes** against official NZTA Traffic and Travel road events. Background checks operate on the saved corridor and do not continuously upload the driver's live GPS position or repeatedly purchase fresh Google routes.

Watch states are normalized to `healthy`, `advisory`, `warning`, `disrupted` and `unknown` when route geometry needs refreshing.

Remote push delivery is a separate layer; the current implementation provides real server-side monitoring and in-app status without claiming APNs/FCM delivery that is not yet wired end-to-end.

## NZTA camera intelligence

Waybi maintains a validated snapshot of New Zealand fixed safety-camera data from the official NZTA source.

The production Worker checks for camera updates every **6 hours** and writes validated snapshots to Workers KV. A new snapshot only replaces the current one when the source date and coordinates pass validation; otherwise Waybi keeps the last known-good dataset.

During navigation, cameras are projected against the active route rather than treated as simple nearby points. The matcher also uses route geometry and road context to reduce false positives from adjacent roads.

The source data does not include every enforcement-direction or lane attribute, so Waybi should be treated as supplementary driving information, not a substitute for road signs or traffic law.

## Parking and arrival

For supported New Zealand destinations, Waybi can surface parking near the destination before navigation starts.

In Auckland, Auckland Transport Open GIS parking data is preferred where available. Published capacity is treated as **static capacity**, not live space availability.

A parking-assisted journey can be handled as:

1. drive to the selected parking location,
2. finish the driving leg,
3. continue with a walking route to the original destination.

## Architecture

```text
┌──────────────────────────────┐
│ Flutter mobile               │
│ Google Maps / Waybi Map         │
│ navigation + road UI         │
└──────────────┬───────────────┘
               │ HTTPS
               ▼
┌──────────────────────────────┐
│ Cloudflare Worker            │
│ API + auth + orchestration   │
├──────────────┬───────────────┤
│ D1           │ Workers KV    │
│ accounts     │ camera cache  │
│ Route Watch  │ sync state    │
│ usage data   │               │
└──────┬───────┴───────┬───────┘
       │               │
       ▼               ▼
    NZTA / AT     Google / Geoapify
                  server-side APIs

┌──────────────────────────────┐
│ Vite PWA                     │
│ served by the same Worker    │
└──────────────────────────────┘
```

### Monorepo

```text
apps/
  mobile/      Flutter iOS / Android navigation app
  server/      Cloudflare Worker API and scheduled jobs
  web/         Vite PWA

packages/
  core/        shared route / camera geometry logic
  contracts/   HTTP API contract
  waybi_friends/ companion room embedded in the navigation app (the standalone
                 Waybi & Friends app lives in yaohuangguan/waybi-friends)

migrations/    Cloudflare D1 migrations
scripts/       data import and mobile development helpers
```

## Technology

- **Mobile:** Flutter / Dart
- **Web:** Vite / TypeScript
- **Backend:** Cloudflare Workers
- **Database:** Cloudflare D1
- **Cache / snapshots:** Workers KV
- **Maps & navigation:** Google Maps Platform, Google Navigation SDK, Flutter Map, OpenFreeMap, OSRM and Photon
- **Road intelligence:** NZTA Traffic and Travel / fixed safety-camera source
- **Parking:** Auckland Transport Open GIS where available
- **Package management:** pnpm workspace

## Development

### Requirements

- Node.js 20+
- pnpm 12.6+
- Flutter SDK for mobile development
- Xcode for iOS builds
- Android SDK / Android Studio for Android builds
- Cloudflare Wrangler for Worker development and deployment

### Install

```bash
corepack enable
pnpm install
```

### Run the web app and Worker locally

```bash
pnpm db:migrate:local
pnpm dev
```

The web app runs at `http://localhost:5173` and proxies `/api` to the local Worker.

### Mobile

```bash
pnpm mobile:doctor
pnpm mobile:dev
```

Useful mobile commands:

```bash
pnpm mobile:devices
pnpm mobile:analyze
pnpm mobile:test
pnpm mobile:build:apk
pnpm mobile:ios
pnpm mobile:ios:install
pnpm mobile:ios:check
pnpm mobile:ios:ipa
```

Provider keys/tokens for local mobile builds belong in local, uncommitted configuration. Do not commit API keys, retired provider tokens or unrestricted server credentials.

Each Mac worktree needs its ignored native iOS configuration as well as any Dart
defines. `MAPS_API_KEY` comes from the private xcconfig included by
`ios/Flutter/Release.xcconfig`; a Dart defines file alone does not populate the
native Maps SDK key. Release installation and IPA commands check the assembled
app's Info.plist and stop on a missing, empty or unresolved key, without printing
the value. `pnpm mobile:ios:check` checks an existing release bundle; use
`node scripts/ios-device.mjs check /path/to/Runner.app` for an archived bundle.

## Testing

```bash
pnpm test
pnpm build:web
pnpm check:worker
pnpm mobile:analyze
pnpm mobile:test
```

The test suite covers route/camera matching, NZTA parsing and snapshot safety, Route Watch evaluation, Worker APIs, map-provider rules, navigation state, parking flows and Flutter UI behavior.

## Cloudflare deployment

Production uses a **full-stack Worker**: the Worker serves the PWA assets and handles `/api/*`.

Typical deployment flow:

```bash
pnpm install
pnpm db:migrate:remote
pnpm deploy
```

Required runtime secrets and provider credentials should be configured through Cloudflare / local environment configuration rather than committed to the repository.

Current production web endpoint:

**https://waybi.co**

Scheduled jobs:

- every **15 minutes** — Route Watch road-event evaluation
- every **6 hours** — NZTA camera dataset refresh

## API

The shared API contract lives in [`packages/contracts/openapi.yaml`](packages/contracts/openapi.yaml).

Key endpoints include:

- `GET /api/health`
- `GET /api/cameras`
- `GET /api/search`
- `GET /api/parking`
- `GET /api/route`
- `GET /api/route-watches`
- `POST /api/route-watches`
- `DELETE /api/route-watches/:id`

Authenticated account, Plus and administrative endpoints are intentionally kept server-side rather than documented as public client contracts.

## Cost Guard

Waybi records aggregate provider usage so product growth can be evaluated against real API cost instead of estimates.

Current tracking includes:

- Google Routes
- Google Places search/details/photos
- Google Navigation destination units
- Geoapify autocomplete

Usage tracking is best-effort and must never interrupt search or active navigation.

## Provider boundaries

Waybi keeps provider-specific content rules explicit.

Google Places and Routes content stays on Google Maps. Waybi Map uses independently sourced OSM data and its own navigation engine; switching maps does not relabel provider content.

This separation is intentional: map switching is a UI choice, not a licence bypass.

## Privacy

Waybi uses location on the device for navigation, route progress and road-intelligence matching.

- live GPS is not continuously stored by Route Watch
- Route Watch background checks use the saved route corridor
- route/search requests are sent only to the services required to perform those operations
- account data and Route Watch state are stored in D1
- billing records store provider transaction/customer identifiers and membership status; payment details are handled by Apple or Stripe
- validated camera snapshots are stored in Workers KV
- API keys and privileged provider credentials must not be committed to the repository

## License

Waybi is **source-available for noncommercial use** under the [PolyForm Noncommercial License 1.0.0](LICENSE).

You may study, run, modify and redistribute the code for permitted noncommercial purposes under that license. **Commercial use, commercial integration, resale, paid services based on this code, or other commercial exploitation is not permitted without a separate written commercial license from the copyright holder.**

This repository is therefore **not licensed under a permissive open-source licence such as MIT or Apache-2.0**. If you want to use Waybi commercially, contact the repository owner for separate licensing.

## Current limitations

- Browser/PWA background navigation is constrained by mobile browser GPS and audio lifecycle rules; the Flutter app is the primary path for sustained native navigation.
- NZTA camera data does not expose every enforcement direction or lane attribute.
- Parking capacity is not equivalent to live availability unless an upstream source explicitly provides live data.
- Route Watch currently provides server-side monitoring and in-app state; remote push delivery is a separate feature.
- Third-party APIs remain subject to their own quotas, licences, availability and billing.

---

<p align="center">
  <img src="apps/web/public/brand/waybi-icon.png" width="88" alt="Waybi icon" />
  <br />
  <strong>Waybi</strong><br />
  A clearer journey through New Zealand.
</p>

## Road Intelligence API preview

Versioned, key-authenticated area/nearby and route-corridor queries are available at `/api/v1/road-intelligence`. See [API usage, quotas and source permissions](apps/server/ROAD_INTELLIGENCE.md).
