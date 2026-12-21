import test from 'node:test';
import assert from 'node:assert/strict';
import { nextBuildNumber, makeReady } from './asc-testflight.mjs';

function fakeApi(routes) {
  const calls = [];
  const handle = method => async (path, body) => {
    calls.push([method, path, body]);
    const route = routes.find(([m, prefix]) => m === method && path.startsWith(prefix));
    if (!route) throw new Error(`unexpected ${method} ${path}`);
    return typeof route[2] === 'function' ? route[2](path) : route[2];
  };
  return { calls, get: handle('GET'), post: handle('POST'), patch: handle('PATCH') };
}

test('next build number is one above the highest uploaded, across pages', async () => {
  const api = fakeApi([
    ['GET', '/v1/builds?filter[app]=1&limit', {
      data: [{ attributes: { version: '9' } }, { attributes: { version: '53' } }],
      links: { next: 'https://api.appstoreconnect.apple.com/v1/builds?cursor=2' },
    }],
    ['GET', '/v1/builds?cursor=2', { data: [{ attributes: { version: '12' } }, { attributes: { version: 'x' } }], links: {} }],
  ]);
  assert.equal(await nextBuildNumber(api, '1', '51'), 54);
});

test('the pubspec floor wins when it is higher', async () => {
  const api = fakeApi([['GET', '/v1/builds', { data: [{ attributes: { version: '3' } }] }]]);
  assert.equal(await nextBuildNumber(api, '1', '10'), 10);
  const empty = fakeApi([['GET', '/v1/builds', { data: [] }]]);
  assert.equal(await nextBuildNumber(empty, '1'), 1);
});

test('ready waits for processing, answers compliance once and adds only to internal groups without all builds', async () => {
  let polls = 0;
  const api = fakeApi([
    ['GET', '/v1/builds?filter[app]=1&filter[version]=54', () => {
      polls += 1;
      const state = polls < 3 ? 'PROCESSING' : 'VALID';
      return { data: polls === 1 ? [] : [{ id: 'b54', attributes: { processingState: state, usesNonExemptEncryption: null } }] };
    }],
    ['PATCH', '/v1/builds/b54', {}],
    ['GET', '/v1/apps/1/betaGroups', { data: [
      { id: 'g1', attributes: { name: 'Team', isInternalGroup: true, hasAccessToAllBuilds: false } },
      { id: 'g2', attributes: { name: 'Everyone internal', isInternalGroup: true, hasAccessToAllBuilds: true } },
      { id: 'g3', attributes: { name: 'Public testers', isInternalGroup: false, hasAccessToAllBuilds: false } },
    ] }],
    ['POST', '/v1/betaGroups/g1/relationships/builds', {}],
  ]);
  const result = await makeReady(api, '1', '54', { wait: async () => {}, log: () => {} });
  assert.equal(polls, 3);
  assert.deepEqual(result.groups, ['Team', 'Everyone internal']);
  assert.deepEqual(api.calls.filter(([m]) => m !== 'GET').map(([m, p]) => `${m} ${p}`),
    ['PATCH /v1/builds/b54', 'POST /v1/betaGroups/g1/relationships/builds']);
});

test('ready fails when the build never becomes valid', async () => {
  const api = fakeApi([['GET', '/v1/builds', { data: [{ id: 'b', attributes: { processingState: 'INVALID' } }] }]]);
  await assert.rejects(makeReady(api, '1', '7', { wait: async () => {}, log: () => {} }), /did not become VALID/);
});
