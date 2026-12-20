# App Privacy preparation — not submitted answers

The public policy lives at `/privacy/` and `/zh/privacy/`; public contact is
`support@waybi.co`. The private forwarding destination is operational configuration
and is not embedded in the published pages. Confirm the legal operator/copyright
name with the owner before the final App Store record.

This inventory is a worksheet for the final build. It is not a declaration of
“no data collected” and does not decide SDK behaviour from the app manifest alone.

| Data flow | Actual use and storage | Disclosure work |
| --- | --- | --- |
| Email, account ID and optional display name | D1 accounts, authentication and sync | Contact info / identifiers; linked to account; app functionality |
| Google/Apple identity | Provider ID and verified identity; configured Apple refresh credentials are encrypted server-side | Verify provider disclosures and final Apple capability/configuration |
| Precise location | On-device position/guidance; search/route origins/destinations/nearby requests leave the device | Separate transient request processing from retained data under Apple's collection definition; review upstream SDK/provider behaviour |
| Saved Home/Work, destinations and routes | Account-linked saved coordinates, recent locations and completed-route history | Location and user content linked to the account; app functionality |
| Friends journal / travel totals | Local journal with supported cloud account backup/sync | User content / identifiers as applicable; map actual final backup fields |
| Notes and place reviews | Saved in the account profile | User content linked to the account; do not describe these as anonymous |
| Community road reports / navigation feedback | Event coordinates, type/time and submitted feedback | Review report visibility, retention and diagnostics; avoid private details |
| API quota/usage counters and errors | Usage accounting, reliability and provider/hosting logs | Review applicable usage/diagnostic categories and account linkage; not an advertising consent claim |
| Purchases if enabled | Apple transaction/product IDs and server-verified entitlement; Stripe backend remains separately configured | Purchase history if used; Waybi does not receive full Apple card details |
| Custom navigation voice (Plus) | Microphone used only while recording; clips stored in the app documents directory on the device and played locally during guidance. Not uploaded, not sent to any voice/TTS vendor, not in account backups. Deleted per clip, all at once, or with the app; device backups (iCloud/Android) may contain the app documents folder | Audio data is not "collected" under Apple's definition while it never leaves the device; re-check if upload, sync or voice cloning is ever added. `NSMicrophoneUsageDescription` and Android `RECORD_AUDIO` declared |
| Support messages | User email and volunteered attachments; planned Cloudflare forwarding to a Google-hosted support inbox | Customer support / user content; real support operation must be verified |

Cloudflare hosts the API/data/caches; Google Cloud hosts the NZ route engine.
Google Places UI Kit and independently sourced map/search/route providers process
the requests needed by their selected features. The final SDK inventory includes
Google Maps/Navigation and sign-in components even when the default map is Waybi
Map. Review actual initialization/telemetry and final bundled privacy manifests.

Runner currently declares UserDefaults reason `CA92.1`. This does not replace
App Privacy labels, an accessible privacy policy, or third-party SDK declarations.
No new tracking-consent promise or zero-collection claim is made by this work.

The active-account deletion API has been tested with a temporary production
account and revoked both sessions. Physical signed-build deletion, Apple
revocation, backups/provider logs and support records need their own checks;
do not claim every recovery copy disappears immediately.

Owner decisions still needed: legal operator name; initial regions; monetization;
actual final SDK data practices; exact retention of support/hosting backups.

## App Store Connect answers for 1.0 (entered 2026-12-20)

These are the App Privacy answers entered in App Store Connect for Waybi 1.0.0.
They combine Waybi's own data flows (the table above) with the privacy
manifests bundled in the SDKs of this build: Google Sign-In, Google Maps SDK
and Google Navigation SDK (read from each package's `PrivacyInfo.xcprivacy`).
MapLibre, AppAuth, GTM session fetcher, Promises and GoogleUtilities declare
no collected data. Where an SDK declares a type, it is disclosed even if Waybi
does not use that part of the SDK.

Tracking: **No** for every type (no data is used for tracking and there is no
App Tracking Transparency prompt).

| App Store Connect type | Linked to the user | Purposes | Why |
| --- | --- | --- | --- |
| Contact Info → Name | Yes | App Functionality | Optional display name; Google Sign-In |
| Contact Info → Email Address | Yes | App Functionality | Account; Google Sign-In; support |
| Contact Info → Phone Number | Yes | App Functionality | Declared by Google Sign-In's manifest |
| Location → Precise Location | Yes | App Functionality, Analytics | Search and routing requests, saved places and trips, road reports; Google Navigation SDK |
| Location → Coarse Location | Yes | App Functionality | Google Sign-In |
| User Content → Customer Support | Yes | App Functionality | Support emails |
| User Content → Other User Content | Yes | App Functionality | Notes, place reviews, road reports, journal backup |
| Identifiers → User ID | Yes | App Functionality, Analytics | Account ID; Google Sign-In |
| Identifiers → Device ID | Yes | App Functionality, Analytics | Google Maps and Navigation SDKs |
| Usage Data → Product Interaction | No | Analytics | Google Maps and Navigation SDKs |
| Usage Data → Other Usage Data | Yes | App Functionality, Analytics | API quota counters; Google Sign-In |
| Diagnostics → Crash Data | No | App Functionality, Analytics | Google Maps and Navigation SDKs |
| Diagnostics → Performance Data | No | Analytics | Google Maps and Navigation SDKs |
| Other Data → Other Data Types | Yes | App Functionality, Analytics | Google SDKs |

Not collected: purchases (StoreKit verifies on the device and no Waybi server
sees iOS transactions), audio (custom voice clips never leave the device),
contacts, health, financial info, browsing and search history (recent searches are kept only on the device,
`SearchHistoryStore`; search text is sent to answer the request), sensitive info.

Re-check this table when an SDK is updated or added: compare the new
`PrivacyInfo.xcprivacy` files with it before each release.

Official guidance: [App Privacy details](https://developer.apple.com/app-store/app-privacy-details/),
[Apple privacy review rules](https://developer.apple.com/app-store/review/guidelines/#privacy),
[NZ collection transparency](https://www.privacy.org.nz/responsibilities/collecting/).
