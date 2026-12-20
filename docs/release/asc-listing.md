# Pushing an App Store listing (`scripts/asc-listing.mjs`)

`scripts/asc-listing.mjs` copies an App Store listing from a JSON file in a
repository into App Store Connect through the App Store Connect API. It is the
same tool for Waybi and for the Waybi apps that live in their own repositories
(Waybi & Friends, Clover 识字, Waybi Road Code).

It never submits anything for review. It fills in what App Store Connect needs
before a person presses **Add for Review**.

## Running it

```sh
# Dry run: reads App Store Connect and prints what it would change.
ASC_KEY_DIR=~/Keys/apple node scripts/asc-listing.mjs 6839138309 . \
  --config=docs/release/app-store-metadata.json

# Apply, optionally one section at a time, and attach a processed build.
ASC_KEY_DIR=~/Keys/apple node scripts/asc-listing.mjs 6839138309 . \
  --config=docs/release/app-store-metadata.json --apply --only=version,review --build=52
```

- `<appId>` is the numeric Apple ID of the app in App Store Connect (Waybi:
  6839138309). `<repoDir>` is the checkout that holds the config and the
  screenshots.
- The config defaults to `release/app-store.json`, the path the other Waybi app
  repositories use.
- Credentials: `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_PATH` (as for
  `asc-beta-review.mjs`), or `ASC_KEY_DIR` pointing at a folder with
  `issuer-id` and `AuthKey_<id>.p8`. The key stays on the release Mac and is
  never printed or committed.

## What each section does

| Section | Reads from the config | Writes in App Store Connect |
| --- | --- | --- |
| `rights` | `contentRights` | content rights declaration |
| `info` | `primaryCategory`, `secondaryCategory`, `localizations.*.name/subtitle/privacyPolicyUrl` | categories and the app information page per language |
| `age` | `ageRatingAsc` (App Store Connect's own field names) | the age-rating questionnaire |
| `version` | `version`, `copyright`, `marketingUrl`, `localizations.*.description/keywords/promotionalText/supportUrl` | renames the one open version to `version` if needed, then fills its text per language |
| `review` | `reviewNotes`, optional `demoAccount` | App Review contact (copied from Waybi's TestFlight review contact) and notes |
| `price` | `price: "free"` | a free price schedule with New Zealand as the base storefront (only if none exists) |
| `availability` | `territories` (`["NZL"]`, or `"ALL"`), or `territoriesExclude` (`["CHN"]`: everywhere else, and territories Apple adds later) | where the app is sold (only if not set yet) |
| `screenshots` | `screenshots[locale][displayType] = [files]` | replaces that screenshot set |
| `build` | `--build=N`, `usesNonExemptEncryption` | attaches a processed (VALID) build to the version, and answers export compliance on it if the build has no answer yet |

Every section is idempotent: a second run prints nothing to change. Text
limits (name and subtitle 30, promotional text 170, keywords 100, description
4000 characters) are checked before anything is sent; App Store Connect counts
characters, so 66 Chinese characters of keywords are fine.

Per-locale `supportUrl`, `privacyPolicyUrl` and `marketingUrl` override the
top-level ones, which is how the Chinese listing links to `/zh/` pages.

## Not covered (done in the App Store Connect website or still to add)

- **App Privacy** ("nutrition labels"): Apple has no API for it.
- **In-app purchases and subscriptions**: they need the Paid Apps Agreement
  first; see [billing](../billing.md) for Waybi Plus.
- **Add for Review / Submit**: a person decides when to submit.
