#!/usr/bin/env node
// App Store Connect helpers for the automatic TestFlight release
// (.github/workflows/ios-testflight.yml):
//
//   node scripts/asc-testflight.mjs next-build [floor]
//     Prints the next free build number: one above the highest build ever
//     uploaded for the app, and at least <floor> (the +N in pubspec.yaml).
//   node scripts/asc-testflight.mjs ready <build number>
//     Waits for the build to finish processing, answers export compliance
//     (standard HTTPS only, exempt) and adds it to the internal groups that do
//     not already get every build.
//
// Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH; optional ASC_APP_ID (default
// Waybi, 6839138309). Prints no secrets.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { ascToken, createClient } from './asc-beta-review.mjs';

export const WAYBI_APP_ID = '6839138309';
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

/** Highest numeric build number across all pages of /builds, plus one, at least floor. */
export async function nextBuildNumber(api, appId, floor = 1) {
  let highest = 0;
  let path = `/v1/builds?filter[app]=${appId}&limit=200&fields[builds]=version`;
  while (path) {
    const page = await api.get(path);
    for (const build of page.data || []) {
      const number = Number(build.attributes?.version);
      if (Number.isInteger(number) && number > highest) highest = number;
    }
    const next = page.links?.next;
    path = next ? next.replace(/^https:\/\/api\.appstoreconnect\.apple\.com/, '') : null;
  }
  return Math.max(highest + 1, Number(floor) || 1);
}

/** Waits for processing, sets export compliance and hands the build to internal testers. */
export async function makeReady(api, appId, buildNumber, { wait = sleep, log = console.log, attempts = 80 } = {}) {
  let build;
  for (let i = 0; i < attempts; i++) {
    const page = await api.get(`/v1/builds?filter[app]=${appId}&filter[version]=${buildNumber}&fields[builds]=version,processingState,usesNonExemptEncryption`);
    build = page.data?.[0];
    log(build ? `processing state: ${build.attributes.processingState}` : 'build not listed yet');
    if (build && build.attributes.processingState !== 'PROCESSING') break;
    await wait(30_000);
  }
  if (!build || build.attributes.processingState !== 'VALID') {
    throw new Error(`Build ${buildNumber} did not become VALID`);
  }
  if (build.attributes.usesNonExemptEncryption == null) {
    await api.patch(`/v1/builds/${build.id}`, { data: { type: 'builds', id: build.id, attributes: { usesNonExemptEncryption: false } } });
    log('export compliance: exempt (standard HTTPS only)');
  }
  const groups = await api.get(`/v1/apps/${appId}/betaGroups?fields[betaGroups]=name,isInternalGroup,hasAccessToAllBuilds`);
  const internal = (groups.data || []).filter(group => group.attributes.isInternalGroup);
  for (const group of internal) {
    if (!group.attributes.hasAccessToAllBuilds) {
      await api.post(`/v1/betaGroups/${group.id}/relationships/builds`, { data: [{ type: 'builds', id: build.id }] });
    }
    log(`internal group: ${group.attributes.name}`);
  }
  return { buildId: build.id, groups: internal.map(group => group.attributes.name) };
}

async function main([command, arg]) {
  const env = process.env;
  for (const key of ['ASC_KEY_ID', 'ASC_ISSUER_ID', 'ASC_KEY_PATH']) {
    if (!env[key]) throw new Error(`Missing ${key}`);
  }
  const privateKeyPem = readFileSync(env.ASC_KEY_PATH, 'utf8');
  const api = createClient({ token: () => ascToken({ keyId: env.ASC_KEY_ID, issuerId: env.ASC_ISSUER_ID, privateKeyPem }) });
  const appId = env.ASC_APP_ID || WAYBI_APP_ID;
  if (command === 'next-build') {
    console.log(await nextBuildNumber(api, appId, arg));
  } else if (command === 'ready' && /^\d+$/.test(arg || '')) {
    await makeReady(api, appId, arg, { log: message => console.error(message) });
  } else {
    throw new Error('usage: asc-testflight.mjs next-build [floor] | ready <build number>');
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  main(process.argv.slice(2)).catch(error => {
    console.error(`::error::${error.message}`);
    process.exit(1);
  });
}
