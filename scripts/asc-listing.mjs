#!/usr/bin/env node
// Push an App Store listing from a JSON config to App Store Connect.
//   node scripts/asc-listing.mjs <appId> <repoDir> [--apply] [--only=a,b] [--build=N] [--config=path/in/repo.json]
// Sections: rights, info, age, version, review, price, availability, screenshots, build.
// Without --apply it only reads App Store Connect and prints what it would change.
// Used for Waybi (--config=docs/release/app-store-metadata.json) and for the
// Waybi apps in their own repos (release/app-store.json by default).
// See docs/release/asc-listing.md.
//
// Credentials: ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH (as for
// asc-beta-review.mjs), or ASC_KEY_DIR holding issuer-id and AuthKey_<id>.p8.
// Nothing secret is printed.
import { readFileSync, readdirSync, statSync } from "node:fs";
import { createHash } from "node:crypto";
import { join, basename } from "node:path";
import { ascToken } from "./asc-beta-review.mjs";

function credentials(env = process.env) {
  if (env.ASC_KEY_ID && env.ASC_ISSUER_ID && env.ASC_KEY_PATH) {
    return { keyId: env.ASC_KEY_ID, issuerId: env.ASC_ISSUER_ID, privateKeyPem: readFileSync(env.ASC_KEY_PATH, "utf8") };
  }
  if (!env.ASC_KEY_DIR) throw new Error("Set ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_PATH, or ASC_KEY_DIR");
  const keyId = env.ASC_KEY_ID || readdirSync(env.ASC_KEY_DIR).find((f) => /^AuthKey_[A-Z0-9]+\.p8$/.test(f))?.slice(8, -3);
  if (!keyId) throw new Error(`No AuthKey_<id>.p8 in ASC_KEY_DIR`);
  return {
    keyId,
    issuerId: readFileSync(join(env.ASC_KEY_DIR, "issuer-id"), "utf8").trim(),
    privateKeyPem: readFileSync(join(env.ASC_KEY_DIR, `AuthKey_${keyId}.p8`), "utf8"),
  };
}

const V1 = "https://api.appstoreconnect.apple.com/v1";
let creds = null;
// path is "/apps/123" (v1) or a full https://api.appstoreconnect.apple.com URL (v2, next links).
async function asc(method, path, body) {
  creds ??= credentials();
  const url = path.startsWith("https://") ? path : V1 + path;
  if (!url.startsWith("https://api.appstoreconnect.apple.com/")) throw new Error(`Not an App Store Connect URL: ${url}`);
  const res = await fetch(url, {
    method,
    headers: { authorization: `Bearer ${ascToken(creds)}`, ...(body ? { "content-type": "application/json" } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  if (res.status === 204) return {};
  const json = await res.json().catch(() => ({}));
  if (!res.ok) {
    const detail = (json.errors || []).map((e) => e.detail || e.title).join("; ");
    throw Object.assign(new Error(`App Store Connect ${method} ${url}: HTTP ${res.status}: ${detail}`), { status: res.status, body: json });
  }
  return json;
}

const V2 = "https://api.appstoreconnect.apple.com/v2";
const CONTACT_SOURCE_APP = "6839138309"; // Waybi's TestFlight review contact is the owner's

const args = process.argv.slice(2);
const appId = args[0];
const repoDir = args[1];
const apply = args.includes("--apply");
const only = (args.find((a) => a.startsWith("--only=")) || "").slice(7).split(",").filter(Boolean);
const buildArg = (args.find((a) => a.startsWith("--build=")) || "").slice(8);
const configArg = (args.find((a) => a.startsWith("--config=")) || "").slice(9);
if (!appId || !repoDir) {
  console.error("usage: node scripts/asc-listing.mjs <appId> <repoDir> [--apply] [--only=...] [--build=N] [--config=path]");
  process.exit(2);
}
const cfg = JSON.parse(readFileSync(join(repoDir, configArg || "release/app-store.json"), "utf8"));
const want = (s) => only.length === 0 || only.includes(s);
const log = (...a) => console.log(...a);
const plan = (what, fn) => (apply ? fn() : (log("  would", what), null));

const get = (p) => asc("GET", p);
const all = async (p) => {
  const out = [];
  let url = p;
  while (url) {
    const r = await asc("GET", url);
    out.push(...(r.data || []));
    url = r.links?.next || null;
  }
  return out;
};
const rel = (type, id) => ({ data: { type, id } });

function pick(obj, keys) {
  const o = {};
  for (const k of keys) if (obj[k] !== undefined && obj[k] !== null) o[k] = obj[k];
  return o;
}
function diff(current, next) {
  const d = {};
  for (const [k, v] of Object.entries(next)) if ((current?.[k] ?? null) !== v) d[k] = v;
  return d;
}

function checkLimits() {
  const problems = [];
  for (const [loc, l] of Object.entries(cfg.localizations || {})) {
    const lim = { name: 30, subtitle: 30, promotionalText: 170, description: 4000 };
    for (const [k, n] of Object.entries(lim)) if (l[k] && [...l[k]].length > n) problems.push(`${loc}.${k} is ${[...l[k]].length} > ${n}`);
    // App Store Connect counts characters, not UTF-8 bytes; it rejects the PATCH itself if it disagrees.
    if (l.keywords && [...l.keywords].length > 100) problems.push(`${loc}.keywords is ${[...l.keywords].length} characters > 100`);
  }
  if (problems.length) {
    console.error("Listing text over the limits:\n  " + problems.join("\n  "));
    process.exit(1);
  }
}

async function editableVersion() {
  const versions = await get(`/apps/${appId}/appStoreVersions?filter[platform]=IOS&limit=10`);
  const editable = ["PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"];
  const open = versions.data.filter((x) => editable.includes(x.attributes.appStoreState));
  const v = open.find((x) => x.attributes.versionString === cfg.version) || (open.length === 1 ? open[0] : null);
  if (!v) throw new Error(`No editable App Store version ${cfg.version}: ${versions.data.map((x) => x.attributes.versionString + ":" + x.attributes.appStoreState).join(", ")}`);
  if (v.attributes.versionString !== cfg.version && !renamed) {
    renamed = true;
    await plan(`rename App Store version ${v.attributes.versionString} -> ${cfg.version}`, () =>
      asc("PATCH", `/appStoreVersions/${v.id}`, { data: { type: "appStoreVersions", id: v.id, attributes: { versionString: cfg.version } } }));
  }
  return v;
}
let renamed = false;
async function editableAppInfo() {
  const infos = await get(`/apps/${appId}/appInfos`);
  return infos.data.find((x) => !["READY_FOR_DISTRIBUTION", "READY_FOR_SALE"].includes(x.attributes.state || x.attributes.appStoreState)) || infos.data[0];
}

async function rights() {
  log("[rights]");
  const app = await get(`/apps/${appId}`);
  if (cfg.contentRights && app.data.attributes.contentRightsDeclaration !== cfg.contentRights) {
    await plan(`set contentRightsDeclaration=${cfg.contentRights}`, () =>
      asc("PATCH", `/apps/${appId}`, { data: { type: "apps", id: appId, attributes: { contentRightsDeclaration: cfg.contentRights } } }));
  }
}

async function info() {
  log("[info]");
  const ai = await editableAppInfo();
  const rels = {};
  if (cfg.primaryCategory) rels.primaryCategory = rel("appCategories", cfg.primaryCategory);
  if (cfg.primarySubcategoryOne) rels.primarySubcategoryOne = rel("appCategories", cfg.primarySubcategoryOne);
  if (cfg.secondaryCategory) rels.secondaryCategory = rel("appCategories", cfg.secondaryCategory);
  const changed = {};
  for (const [k, r] of Object.entries(rels)) {
    let cur = null;
    try { cur = (await get(`/appInfos/${ai.id}/${k}`)).data?.id ?? null; } catch (e) { if (e.status !== 404) throw e; }
    if (cur !== r.data.id) changed[k] = r;
  }
  if (Object.keys(changed).length) {
    await plan(`set categories ${Object.values(changed).map((r) => r.data.id).join(", ")}`, () =>
      asc("PATCH", `/appInfos/${ai.id}`, { data: { type: "appInfos", id: ai.id, relationships: changed } }));
  }
  const locs = await all(`/appInfos/${ai.id}/appInfoLocalizations?limit=50`);
  for (const [locale, l] of Object.entries(cfg.localizations || {})) {
    const next = pick({ name: l.name, subtitle: l.subtitle, privacyPolicyUrl: l.privacyPolicyUrl || cfg.privacyPolicyUrl }, ["name", "subtitle", "privacyPolicyUrl"]);
    const cur = locs.find((x) => x.attributes.locale === locale);
    if (cur) {
      const d = diff(cur.attributes, next);
      if (Object.keys(d).length) await plan(`update app info ${locale}: ${Object.keys(d).join(", ")}`, () =>
        asc("PATCH", `/appInfoLocalizations/${cur.id}`, { data: { type: "appInfoLocalizations", id: cur.id, attributes: d } }));
    } else {
      await plan(`create app info ${locale}`, () =>
        asc("POST", "/appInfoLocalizations", { data: { type: "appInfoLocalizations", attributes: { locale, ...next }, relationships: { appInfo: rel("appInfos", ai.id) } } }));
    }
  }
}

async function age() {
  log("[age]");
  if (!cfg.ageRatingAsc) { log("  no ageRatingAsc in release/app-store.json; skipped"); return; }
  const ai = await editableAppInfo();
  const decl = await get(`/appInfos/${ai.id}/ageRatingDeclaration`);
  const d = diff(decl.data.attributes, cfg.ageRatingAsc);
  if (Object.keys(d).length) await plan(`set age rating: ${JSON.stringify(d)}`, () =>
    asc("PATCH", `/ageRatingDeclarations/${decl.data.id}`, { data: { type: "ageRatingDeclarations", id: decl.data.id, attributes: d } }));
}

async function version() {
  log("[version]");
  const v = await editableVersion();
  const locs = await all(`/appStoreVersions/${v.id}/appStoreVersionLocalizations?limit=50`);
  for (const [locale, l] of Object.entries(cfg.localizations || {})) {
    const next = pick({ description: l.description, keywords: l.keywords, promotionalText: l.promotionalText, supportUrl: l.supportUrl || cfg.supportUrl, marketingUrl: l.marketingUrl || cfg.marketingUrl },
      ["description", "keywords", "promotionalText", "supportUrl", "marketingUrl"]);
    const cur = locs.find((x) => x.attributes.locale === locale);
    if (cur) {
      const d = diff(cur.attributes, next);
      if (Object.keys(d).length) await plan(`update version ${locale}: ${Object.keys(d).join(", ")}`, () =>
        asc("PATCH", `/appStoreVersionLocalizations/${cur.id}`, { data: { type: "appStoreVersionLocalizations", id: cur.id, attributes: d } }));
    } else {
      await plan(`create version ${locale}`, () =>
        asc("POST", "/appStoreVersionLocalizations", { data: { type: "appStoreVersionLocalizations", attributes: { locale, ...next }, relationships: { appStoreVersion: rel("appStoreVersions", v.id) } } }));
    }
  }
  if (cfg.copyright && v.attributes.copyright !== cfg.copyright) {
    await plan(`set copyright`, () => asc("PATCH", `/appStoreVersions/${v.id}`, { data: { type: "appStoreVersions", id: v.id, attributes: { copyright: cfg.copyright } } }));
  }
}

async function review() {
  log("[review]");
  const v = await editableVersion();
  const src = (await get(`/apps/${CONTACT_SOURCE_APP}/betaAppReviewDetail`)).data.attributes;
  const next = {
    contactFirstName: src.contactFirstName, contactLastName: src.contactLastName,
    contactPhone: src.contactPhone, contactEmail: src.contactEmail,
    demoAccountRequired: Boolean(cfg.demoAccount), notes: cfg.reviewNotes || null,
  };
  if (cfg.demoAccount) { next.demoAccountName = cfg.demoAccount.name; next.demoAccountPassword = cfg.demoAccount.password; }
  let cur = null;
  try { cur = (await get(`/appStoreVersions/${v.id}/appStoreReviewDetail`)).data; } catch (e) { if (e.status !== 404) throw e; }
  if (cur) {
    const d = diff(cur.attributes, next);
    if (Object.keys(d).length) await plan(`update review detail: ${Object.keys(d).join(", ")}`, () =>
      asc("PATCH", `/appStoreReviewDetails/${cur.id}`, { data: { type: "appStoreReviewDetails", id: cur.id, attributes: d } }));
  } else {
    await plan("create review detail (contact copied from Waybi's TestFlight review details)", () =>
      asc("POST", "/appStoreReviewDetails", { data: { type: "appStoreReviewDetails", attributes: next, relationships: { appStoreVersion: rel("appStoreVersions", v.id) } } }));
  }
}

async function price() {
  log("[price]");
  if (cfg.price !== "free") { log("  only free apps are handled; skipped"); return; }
  try { const s = await get(`/apps/${appId}/appPriceSchedule`); if (s.data) { log("  price schedule exists"); return; } } catch (e) { if (e.status !== 404) throw e; }
  const points = await get(`/apps/${appId}/appPricePoints?filter[territory]=NZL&limit=5`);
  const free = points.data.find((p) => Number(p.attributes.customerPrice) === 0);
  if (!free) throw new Error("No free price point for NZL");
  await plan("set price: free (base territory NZ)", () =>
    asc("POST", "/appPriceSchedules", {
      data: { type: "appPriceSchedules", relationships: {
        app: rel("apps", appId), baseTerritory: rel("territories", "NZL"),
        manualPrices: { data: [{ type: "appPrices", id: "${p0}" }] } } },
      included: [{ type: "appPrices", id: "${p0}", attributes: { startDate: null }, relationships: { appPricePoint: rel("appPricePoints", free.id) } }],
    }));
}

async function availability() {
  log("[availability]");
  try { const a = await get(`/apps/${appId}/appAvailabilityV2`); if (a.data) { log("  availability exists"); return; } } catch (e) { if (e.status !== 404) throw e; }
  const territories = await all("/territories?limit=200");
  // Apple wants every territory in the request, each marked available or not.
  const allIds = territories.map((t) => t.id);
  // "territories": ["NZL"] limits sale to those; "territoriesExclude": ["CHN"] sells
  // everywhere else, including territories Apple adds later; neither means everywhere.
  const only = cfg.territories && cfg.territories !== "ALL" ? cfg.territories : null;
  const excluded = cfg.territoriesExclude || [];
  const ids = only || allIds.filter((t) => !excluded.includes(t));
  await plan(`make available in ${ids.length} of ${allIds.length} territories`, () =>
    asc("POST", `${V2}/appAvailabilities`, {
      data: { type: "appAvailabilities", attributes: { availableInNewTerritories: !only },
        relationships: { app: rel("apps", appId), territoryAvailabilities: { data: allIds.map((t) => ({ type: "territoryAvailabilities", id: `\${${t}}` })) } } },
      included: allIds.map((t) => ({ type: "territoryAvailabilities", id: `\${${t}}`, attributes: { available: ids.includes(t) }, relationships: { territory: rel("territories", t) } })),
    }));
}

async function uploadAsset(kind, createBody, file) {
  const bytes = readFileSync(file);
  const created = await asc("POST", `/${kind}`, createBody(basename(file), bytes.length));
  const id = created.data.id;
  for (const op of created.data.attributes.uploadOperations) {
    const headers = Object.fromEntries((op.requestHeaders || []).map((h) => [h.name, h.value]));
    const res = await fetch(op.url, { method: op.method, headers, body: bytes.subarray(op.offset, op.offset + op.length) });
    if (!res.ok) throw new Error(`upload ${basename(file)} part at ${op.offset}: HTTP ${res.status}`);
  }
  const md5 = createHash("md5").update(bytes).digest("hex");
  await asc("PATCH", `/${kind}/${id}`, { data: { type: kind, id, attributes: { uploaded: true, sourceFileChecksum: md5 } } });
  return id;
}

async function screenshots() {
  log("[screenshots]");
  const v = await editableVersion();
  const locs = await all(`/appStoreVersions/${v.id}/appStoreVersionLocalizations?limit=50`);
  for (const [locale, sets] of Object.entries(cfg.screenshots || {})) {
    const loc = locs.find((x) => x.attributes.locale === locale);
    if (!loc) { log(`  no version localization ${locale} yet; run the version section first`); continue; }
    const existing = await all(`/appStoreVersionLocalizations/${loc.id}/appScreenshotSets?limit=50`);
    for (const [displayType, files] of Object.entries(sets)) {
      for (const f of files) statSync(join(repoDir, f));
      let set = existing.find((s) => s.attributes.screenshotDisplayType === displayType);
      if (!apply) { log(`  would replace ${locale} ${displayType} with ${files.length} screenshots`); continue; }
      if (!set) set = (await asc("POST", "/appScreenshotSets", { data: { type: "appScreenshotSets", attributes: { screenshotDisplayType: displayType }, relationships: { appStoreVersionLocalization: rel("appStoreVersionLocalizations", loc.id) } } })).data;
      for (const old of await all(`/appScreenshotSets/${set.id}/appScreenshots?limit=50`)) await asc("DELETE", `/appScreenshots/${old.id}`);
      for (const f of files) {
        await uploadAsset("appScreenshots", (fileName, fileSize) => ({ data: { type: "appScreenshots", attributes: { fileName, fileSize }, relationships: { appScreenshotSet: rel("appScreenshotSets", set.id) } } }), join(repoDir, f));
        log(`  uploaded ${locale} ${displayType} ${f}`);
      }
    }
  }
}

async function build() {
  log("[build]");
  if (!buildArg) { log("  pass --build=N to attach a build"); return; }
  const v = await editableVersion();
  const builds = await get(`/builds?filter[app]=${appId}&filter[version]=${buildArg}&limit=5&include=preReleaseVersion`);
  const b = builds.data.find((x) => x.attributes.processingState === "VALID");
  if (!b) throw new Error(`No VALID build ${buildArg}`);
  // Export compliance: "usesNonExemptEncryption": false in the config answers it for a build
  // whose Info.plist does not (only HTTPS and other encryption built into iOS is exempt).
  if (b.attributes.usesNonExemptEncryption === null) {
    if (typeof cfg.usesNonExemptEncryption === "boolean") {
      await plan(`answer export compliance on build ${buildArg}: usesNonExemptEncryption=${cfg.usesNonExemptEncryption}`, () =>
        asc("PATCH", `/builds/${b.id}`, { data: { type: "builds", id: b.id, attributes: { usesNonExemptEncryption: cfg.usesNonExemptEncryption } } }));
    } else log("  note: export compliance is not answered on this build");
  }
  await plan(`attach build ${buildArg}`, () =>
    asc("PATCH", `/appStoreVersions/${v.id}`, { data: { type: "appStoreVersions", id: v.id, relationships: { build: rel("builds", b.id) } } }));
}

checkLimits();
log(`${apply ? "APPLY" : "DRY RUN"} for app ${appId} from ${repoDir}`);
const sections = { rights, info, age, version, review, price, availability, screenshots, build };
let failed = 0;
for (const [name, fn] of Object.entries(sections)) {
  if (!want(name)) continue;
  try { await fn(); } catch (e) { failed++; console.error(`  ${name} failed: ${String(e.message).slice(0, 600)}`); }
}
process.exit(failed ? 1 : 0);
