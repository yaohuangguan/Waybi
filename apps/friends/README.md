# Waybi & Friends (standalone iPhone app)

The standalone App Store app for the Waybi & Friends companion room.
Bundle ID `co.waybi.friends`; home-screen name "Waybi Friends"; iPhone only,
portrait, iOS 16+.

The game itself lives in [`packages/waybi_friends`](../../packages/waybi_friends),
which the navigation app (`apps/mobile`) also embeds under Me → Waybi & Friends.
This app is a thin shell: `lib/main.dart` runs `WaybiFriendsApp`, which is the
package's standalone room (Home / Journal / Bag) without the prototype
"Bring home" shortcut. Its save key is `waybis_way_home_v1`, the same as the
earlier standalone prototype, so a prototype save upgrades in place.

Why Flutter and not another engine, and the phased plan (notifications,
widgets, Live Activity, in-app purchases, save import from the navigation
app): [engine research](../../docs/research/waybi-friends-engine-2026-12.md).

## Develop

```sh
cd apps/friends
flutter pub get
flutter analyze
flutter test
flutter run            # iOS simulator or a connected iPhone
```

CI runs analyze and tests on every push, and builds an unsigned iOS app on
pull requests (`.github/workflows/ci.yml`).

## App icon

`assets/icon/app_icon.png` is composed from the package's character art by
`tool/make_icon.py` (run from the repository root). After changing it,
regenerate the iOS icon set:

```sh
dart run flutter_launcher_icons
```

## First TestFlight upload

These steps need the account owner in App Store Connect:

1. Create a new app: platform iOS, name **Waybi & Friends**, primary language
   English (Australia), bundle ID `co.waybi.friends`, SKU e.g.
   `waybi-friends-ios`. If the bundle ID is not listed yet, register it under
   Certificates, Identifiers & Profiles first, or let the first signed archive
   register it (automatic signing with `-allowProvisioningUpdates`).
2. Run **Actions → iOS TestFlight (Waybi & Friends) → Run workflow**. It uses
   the same `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8_BASE64` secrets as the
   navigation app ([TestFlight CI](../../docs/release/testflight-ci.md)).
3. Raise the `+N` build number in `pubspec.yaml`, or pass `build_number`, for
   every later upload.

Store listing draft: [`docs/release/friends-app-store-metadata.json`](../../docs/release/friends-app-store-metadata.json).
