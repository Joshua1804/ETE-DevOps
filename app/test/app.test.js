'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { createApp } = require('../app');

let server, base;
test.before(() => new Promise((r) => {
  server = createApp().listen(0, () => { base = `http://127.0.0.1:${server.address().port}`; r(); });
}));
test.after(() => server.close());

test('healthz returns ok', async () => {
  const r = await fetch(`${base}/healthz`);
  assert.strictEqual(r.status, 200);
  assert.deepStrictEqual(await r.json(), { status: 'ok' });
});
test('voting increments counters', async () => {
  await fetch(`${base}/api/vote/cats`, { method: 'POST' });
  const r = await fetch(`${base}/api/vote/cats`, { method: 'POST' });
  assert.strictEqual((await r.json()).cats, 2);
});
test('invalid vote rejected', async () => {
  const r = await fetch(`${base}/api/vote/birds`, { method: 'POST' });
  assert.strictEqual(r.status, 400);
});
test('metrics exposed', async () => {
  const r = await fetch(`${base}/metrics`);
  assert.match(await r.text(), /http_requests_total/);
});
