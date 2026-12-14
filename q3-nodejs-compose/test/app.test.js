'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { createApp } = require('../src/app');

let server, base;
test.before(() => new Promise(r => { server = createApp(null).listen(0, () => { base = `http://127.0.0.1:${server.address().port}`; r(); }); }));
test.after(() => server.close());

test('GET / returns greeting', async () => {
  const body = await (await fetch(base + '/')).json();
  assert.strictEqual(body.app, 'visitor-notes');
});
test('GET /health works without db', async () => {
  const r = await fetch(base + '/health');
  assert.strictEqual(r.status, 200);
});
test('GET /version returns package version', async () => {
  const body = await (await fetch(base + '/version')).json();
  assert.strictEqual(body.version, '1.0.0');
});
test('GET /version returns package version', async () => {
  const body = await (await fetch(base + '/version')).json();
  assert.strictEqual(body.version, '1.0.0');
});
