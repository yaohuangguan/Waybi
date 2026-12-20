# App Store screenshots

Six iPhone 6.9" screenshots (1320 × 2868, App Store Connect display type
`APP_IPHONE_67`) per language, following the screenshot plan in
[the positioning doc](../../positioning-nz-camera-navigation.md):

| File | Scene | Caption (en / zh) |
| --- | --- | --- |
| `01.png` | Driving south on SH2 near Pōkeno (Sky Tower → Thames), 300 m before an NZTA average-speed camera | Know every NZTA camera before you reach it. / 前方 300 米区间测速，提前知道 |
| `02.png` | Coming off the Harbour Bridge into the city (Takapuna Beach → Britomart), 140 m before the all-day Fanshawe Street bus lane | Auckland bus lanes, called out in time. / 奥克兰公交车道，提前提醒 |
| `03.png` | Route preview with the Journey Brief, Sky Tower → Thames | ETA, traffic and cameras on route, before you go. / 出发前就知道沿途有几个摄像头 |
| `04.png` | The home map over Auckland with the NZTA camera layer | Every published NZTA fixed camera, updated automatically. / 全国官方摄像头地图，自动更新 |
| `05.png` | Chinese guidance at night, Ponsonby → Auckland War Memorial Museum, with lane arrows | English or Chinese voice guidance. / 中文语音导航，中英文随时切换 |
| `06.png` | The Waybi Plus page | One-time unlock, not a subscription. 7 days free. / 一次买断，不是订阅，免费试用 7 天 |

`en-AU/` is used for both English listings (en-AU and en-GB); `zh-Hans/` for the
Simplified Chinese listing. `docs/release/app-store-metadata.json` lists them
under `screenshots`, and `scripts/asc-listing.mjs --only=screenshots` replaces
the sets in App Store Connect (see [asc-listing.md](../asc-listing.md)).

## How they are made

Every screen is the production widget tree, rendered by
`apps/mobile/tool/store_screenshots.dart` on the iOS simulator with live data:
the published NZTA camera list from `https://waybi.co/api/cameras`, Waybi
routing, and the bundled Auckland Transport bus-lane list. Routes run between
public places only. The vehicle position is a point on the real route and the
speed limit is the one the NZTA speed limit register gives there, so no GPS,
account or purchase is involved; on the Plus page the two products are
listed as StoreKit returns them (NZ$19.99 and the NZ$0 trial), and nothing is
bought.

1. Build the entrypoint for an iPhone 6.9" simulator (iPhone 16/17 Pro Max or
   later) and install it:

   ```sh
   cd apps/mobile
   flutter build ios --simulator --debug -t tool/store_screenshots.dart
   xcrun simctl install <udid> build/ios/iphonesimulator/Runner.app
   xcrun simctl status_bar <udid> override --dataNetwork wifi --wifiBars 3 \
     --cellularBars 4 --batteryState charged --batteryLevel 100
   ```

2. For each scene 1–6 and language `en`/`zh`, write the request into the app's
   Documents, set the status-bar clock to the real time (the app shows arrival
   times from the clock), launch, wait about 20 seconds for the map tiles and
   take the capture. Scene 5 is always Chinese and uses dark appearance; the
   others use light.

   ```sh
   data=$(xcrun simctl get_app_container <udid> co.waybi.ios data)
   echo "1 en" > "$data/Documents/waybi-shot.txt"
   xcrun simctl ui <udid> appearance light
   xcrun simctl status_bar <udid> override --time "$(date +%-I:%M)"
   xcrun simctl terminate <udid> co.waybi.ios; xcrun simctl launch <udid> co.waybi.ios
   sleep 20; xcrun simctl io <udid> screenshot raw/1-en.png
   ```

3. Add the caption band and device frame (Pillow):

   ```sh
   python3 -I scripts/compose-store-screenshots.py raw fonts
   ```

   `fonts` holds `InterDisplay-Bold.otf` and `InterDisplay-SemiBold.otf` from
   [Inter](https://github.com/rsms/inter) and `NotoSansSC.ttf`, the variable
   [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc)
   font; both are under the SIL Open Font License and are not committed here.

Check every composed file at full size before uploading: map tiles fully
loaded, no loading bars, no debug banner, the status-bar clock matching the
arrival time, and nothing but public places on screen.
