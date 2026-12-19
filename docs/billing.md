# Waybi Plus billing

Waybi Plus on iOS is a **one-time unlock with a 7-day free trial**, not a subscription. Flutter uses Apple's StoreKit 2 through `in_app_purchase` (`apps/mobile/lib/data/unlock_store.dart`). The purchase is verified and restored on the device; no Waybi server or account is involved, so buyers keep Plus even if the Waybi backend is unavailable. Stripe backend APIs are retained for a future website channel; the iOS app does not open Stripe Checkout or link to website purchases.

App Store Connect products have not been provisioned yet. Until they exist, the Plus page shows the fallback price NZ$19.99 with a disabled "Unlock coming soon" button.

## Apple setup

Bundle ID `co.waybi.ios`. Create two **non-consumable** in-app purchases (no subscription group):

| Product ID | Reference name | Price (NZ) | Family Sharing | Purpose |
| --- | --- | --- | --- | --- |
| `co.waybi.ios.unlock` | Waybi Plus | NZ$19.99 (NZ$9.99 launch price for the first 14 days) | **Off at launch, on from day 15** | Unlocks Plus for good |
| `co.waybi.ios.unlock.trial7` | 7-day Trial | NZ$0.00 (free) | **Never** | Starts the free trial |

### Owner decisions (2026-12-19)

- **Family Sharing for `co.waybi.ios.unlock`: off at launch, on from day 15**,
  the day the price returns from NZ$9.99 to NZ$19.99. Leave it off when
  creating the product. Why:
  - Apple does not let it be turned off once it is on, but it can be turned
    on at any time. For non-consumables, turning it on later also shares
    purchases made before
    ([Apple](https://developer.apple.com/help/app-store-connect/configure-in-app-purchase-settings/turn-on-family-sharing-for-in-app-purchases)),
    so early-bird buyers get it too.
  - The two-week early-bird window stays about individual purchases: a
    second driver in the family buys their own copy instead of sharing one.
  - Day 15 gets a second announcement: "back to NZ$19.99, and now one
    purchase covers the whole family".

  Shared family members receive a verified `co.waybi.ios.unlock` transaction
  through `Transaction.currentEntitlements`, and the app already unlocks on
  any such restored transaction, so no app change is needed.
- **Never turn on Family Sharing for `co.waybi.ios.unlock.trial7`.** The app takes the
  earliest trial transaction as the trial start. If the trial were shared,
  family members would inherit the organiser's start date and could never start
  their own trial.
- **Launch price: NZ$9.99 for the first 14 days after release, then NZ$19.99.**
  Set the base price to NZ$19.99 with New Zealand as the base storefront. Then,
  in the in-app purchase's price schedule, add a planned NZ$9.99 price that
  starts on release day and ends 14 days later. Non-consumables have no
  introductory offers, so a scheduled price is the only way to do this. Other
  storefronts follow the base storefront automatically. The app shows the
  live App Store price (`offer.price`); `unlockFallbackPrice` (NZ$19.99) appears
  only when the store is unavailable.
- **On release day, alongside the price schedule:**
  - switch the App Store promotional text to `promotionalTextLaunch` in
    `docs/release/app-store-metadata.json`;
  - set the website's `VITE_PLUS_LAUNCH_PRICE_UNTIL` to the last New Zealand
    date of the launch price (see [website download](website-download.md)).

  The website badge ends by itself on the day after that date. Check the
  live App Store price the morning the launch price ends.
- **On day 15 (the first day back at NZ$19.99):**
  - App Store Connect → Waybi → In-App Purchases → `co.waybi.ios.unlock` →
    Family Sharing → **Turn On** (it cannot be undone);
  - add `familySharingLineFromDay15` back into each App Store description and
    switch the promotional text to `promotionalTextFromDay15`, both in
    `docs/release/app-store-metadata.json`;
  - make sure the website's `VITE_PLUS_FAMILY_SHARING_FROM` is that date and
    the site is redeployed. It can be set ahead of time, together with
    `VITE_PLUS_LAUNCH_PRICE_UNTIL`: the Family Sharing lines appear by
    themselves on that New Zealand date.
- **Known limit:** like a refund, a family member who leaves the family group
  keeps the cached unlock on devices that already have it. New installs follow
  StoreKit's current entitlements.

The free trial follows App Review guideline 3.1.1 for apps without subscriptions: a NZ$0 non-consumable whose name states the trial length ("7-day Trial"). Before the trial starts, the Plus page states its duration, the features that lock when it ends, and the one-time App Store price, and says the trial costs nothing and does not renew. Give both products localized display names and descriptions (English and Simplified Chinese), a review screenshot of the Plus page, and complete the Paid Apps agreement, tax and banking details.

How the entitlement works:

- **Purchase:** StoreKit 2 only reports transactions whose signatures Apple verified on the device. A verified `co.waybi.ios.unlock` transaction unlocks Plus; the trial product records its purchase date as the trial start.
- **Trial:** active for 7 days from the trial transaction's purchase date. A restore on a new install brings back the original date, so the trial cannot be repeated. The latest time the app has seen is kept, so setting the device clock back does not extend the trial.
- **Restore:** the Plus page's **Restore purchases** reads `Transaction.currentEntitlements` (no Apple ID prompt on StoreKit 2). The app also does this quietly at launch.
- **Offline:** the unlock and trial start are cached in shared preferences; Plus keeps working without a network or the Waybi server.
- **Server Plus accounts:** an account whose server plan is `plus` (manual grants, App Review demo account) also counts as unlocked and keeps Route Watch / Smart Commute, which need the server and are not sold with the one-time unlock.
- **Known limit:** a refunded purchase is not re-locked on devices that already cached the unlock; StoreKit 2 drops it from current entitlements on new installs.

The older server-side Apple subscription verification (`/api/billing/apple/*`, `APPLE_IAP_*` secrets, migration `0010_apple_billing.sql`) is no longer used by the iOS app. It is left in place for existing records and can be removed separately.

## Stripe setup (website channel)

Create a Waybi Plus product with recurring NZD prices of 499 cents/month and 3999 cents/year. Configure Worker secrets:

| Secret | Value |
| --- | --- |
| `STRIPE_SECRET_KEY` | Server secret for the chosen test/live mode |
| `STRIPE_PRICE_MONTHLY` | Monthly recurring price ID |
| `STRIPE_PRICE_ANNUAL` | Annual recurring price ID |
| `STRIPE_WEBHOOK_SECRET` | Endpoint signing secret |

Enable the Customer Portal for payment method updates and cancellation. Optionally set `STRIPE_PORTAL_CONFIGURATION` to its configuration ID. Register `/api/billing/webhook` on the public Worker origin for:

- `checkout.session.completed`
- `checkout.session.async_payment_succeeded`
- `customer.subscription.created`, `customer.subscription.updated`, `customer.subscription.deleted`
- `invoice.paid`, `invoice.payment_failed`

Match the webhook endpoint's API version to the pinned Stripe SDK's default API version. Use consistent test/live keys, prices and webhook secrets. Hosted Checkout and Portal sessions are tied to the authenticated Waybi user. The server chooses prices, validates webhook signatures against the raw body, deduplicates fulfilled events and fetches current subscription state to handle delayed events. A success URL alone does not grant access. Existing manual or paid Plus accounts cannot start a second checkout.

The authenticated backend exposes `GET /api/billing/status`, `POST /api/billing/checkout` (`plan`, `language`), `POST /api/billing/confirm` (`sessionId`) and `POST /api/billing/portal`. Public prices are at `GET /api/billing/plans`. Browser mutations require the same origin and `x-waybi-client: web`. Checkout/Portal return URLs currently target `/subscribe`; build that separate website flow before enabling public Stripe purchases. These APIs are deliberately not exposed as a purchasing option inside the iOS app.

## Deploy and validate

Run `pnpm db:migrate:remote` before `pnpm deploy`. Migrations `0009_stripe_billing.sql` and `0010_apple_billing.sql` add provider records without replacing existing user accounts or manual Plus entitlements.

Automated validation:

```sh
pnpm test
pnpm build:web
pnpm check:worker
cd apps/mobile
flutter analyze
flutter test
```

`flutter run -d web-server --target tool/plus_preview.dart` renders the actual Flutter Plus and Trips widgets with clearly labeled sample data for visual checks. It cannot process purchases. `test/unlock_store_test.dart` and `test/plus_page_test.dart` use a StoreKit double to cover the trial window, restored trial dates, clock rollback, purchase, restore, cancellation, offline use and legacy server Plus; these checks are not a real Apple payment test.

After the two products exist, validate on a signed iPhone/TestFlight build with an Apple sandbox tester: the localized price (NZ$9.99 during the launch window, otherwise NZ$19.99), from day 15 a Family Sharing member restoring Plus on their own Apple ID, starting the trial (no charge), the trial status (sandbox does not shorten a trial built on a non-consumable, so check the days-left count rather than waiting a week), buying the unlock, cancelling the payment sheet, deleting and reinstalling then **Restore purchases**, and using Plus in flight mode. Test Stripe separately with test Checkout and signed webhook retries before enabling live mode.

Before App Store submission, set the application's privacy-policy URL and in-app purchase metadata in App Store Connect. The native page links Apple's standard EULA and the localized public privacy, terms and support pages at `https://waybi.co/privacy/`, `/terms/` and `/support/` (with `/zh/` equivalents). This change does not submit the application or configure merchant accounts.

References: [Flutter in_app_purchase](https://pub.dev/packages/in_app_purchase), [Apple App Store Server API](https://developer.apple.com/documentation/appstoreserverapi), [Apple In-App Purchase key setup](https://github.com/apple/app-store-server-library-node#obtaining-an-in-app-purchase-key-from-app-store-connect), [Stripe webhooks](https://docs.stripe.com/webhooks).
