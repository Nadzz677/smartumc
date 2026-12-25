const test = require('node:test');
const assert = require('node:assert/strict');
const { HttpsError } = require('firebase-functions/v2/https');
const { createSmartUmcServer } = require('../lib/server');

async function withServer(server, fn) {
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const { port } = server.address();
  try {
    await fn(`http://127.0.0.1:${port}`);
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
}

test('createSmartUmcServer serves health, verifies Bearer tokens, and formats callable results & errors', async () => {
  const server = createSmartUmcServer({
    projectId: 'smartumc-2cdc4',
    verifyIdToken: async (token) => {
      if (token === 'valid-token') {
        return { uid: 'admin-1', role: 'super_admin', active: true };
      }
      throw new Error('bad token');
    },
    callables: {
      echoPing: {
        run: async (req) => {
          if (!req.auth) throw new HttpsError('unauthenticated', 'Sign in required.');
          return { uid: req.auth.uid, received: req.data };
        },
      },
    },
  });

  await withServer(server, async (base) => {
    const health = await fetch(`${base}/health`);
    assert.equal(health.status, 200);
    const healthJson = await health.json();
    assert.equal(healthJson.ok, true);
    assert.equal(healthJson.projectId, 'smartumc-2cdc4');
    assert.equal(healthJson.functions, 1);

    const missing = await fetch(`${base}/nonExistent`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ data: {} }),
    });
    assert.equal(missing.status, 404);

    const unauth = await fetch(`${base}/echoPing`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ data: { hello: 'world' } }),
    });
    assert.equal(unauth.status, 401);
    const unauthJson = await unauth.json();
    assert.equal(unauthJson.error.status, 'UNAUTHENTICATED');

    const ok = await fetch(`${base}/echoPing`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer valid-token',
      },
      body: JSON.stringify({ data: { hello: 'world' } }),
    });
    assert.equal(ok.status, 200);
    const okJson = await ok.json();
    assert.deepEqual(okJson, { result: { uid: 'admin-1', received: { hello: 'world' } } });
  });
});
