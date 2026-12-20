# Pages for the separate Waybi apps

Each Waybi app that lives in its own repository (Waybi Road Code, Clover 识字 and
Waybi & Friends, at `/road-code/`, `/clover/` and `/friends/`) gets three pages on waybi.co:

| Page | URL | Used as |
| --- | --- | --- |
| Landing | `https://waybi.co/<slug>/` | App Store Connect marketing URL |
| Privacy policy | `https://waybi.co/<slug>/privacy/` | App Store Connect privacy policy URL |
| Support | `https://waybi.co/<slug>/support/` | App Store Connect support URL |

## How it works

- `apps/web/content/apps/<slug>/app.json` holds the landing page copy (English and Chinese),
  the App Store id and the page titles and descriptions.
- `privacy.md` and `support.md` are copied word for word from the app's own repository
  (`release/privacy.md` and `release/support.md`). The app repository is the source; when
  its text changes, copy the files here again. The generator understands headings,
  paragraphs, `- ` lists, `|` tables (header row, then a `| --- |` divider row) and a `---`
  line between the English and Chinese halves.
- `node scripts/generate-app-pages.mjs` writes the HTML into `apps/web/public/<slug>/`.
  `pnpm build:web` runs it, and CI fails if the committed HTML is out of date.
- `app.json` can add more pages under `pages` (Clover's `stroke-data` page). Each one is
  rendered from `<page>.md`; files listed in its `files` (Clover: `strokes.json` and the
  Arphic licence `ARPHICPL.TXT`) are kept in `apps/web/public/<slug>/<page>/`, copied
  unchanged from the app's release, and linked at the end of the page.
- Screenshots on the landing page are 440 px wide JPEG copies of the app's App Store
  screenshots, stored next to the page.
- Set `appStoreLive` to `true` once the app is on sale; the landing page then links to
  `https://apps.apple.com/nz/app/id<appStoreId>` instead of saying "coming soon".
- Add each new page URL to `apps/web/public/sitemap.xml`; `node scripts/seo-smoke.mjs`
  (after the web build) checks titles, descriptions, canonical links and length.
