'use strict';
const express = require('express');

// `db` is injected so the app can be unit-tested without MongoDB.
function createApp(db) {
  const app = express();
  app.use(express.json());
  app.get('/', (_req, res) => res.json({ app: 'visitor-notes', message: 'Hello from Node.js + MongoDB!' }));
  app.get('/version', (_req, res) => res.json({ version: require('../package.json').version }));
  app.get('/health', async (_req, res) => {
    try { if (db) await db.command({ ping: 1 }); res.json({ status: 'ok', db: db ? 'connected' : 'not-configured' }); }
    catch (e) { res.status(503).json({ status: 'degraded', error: e.message }); }
  });
  app.get('/visits', async (_req, res) => {
    if (!db) return res.status(503).json({ error: 'db not configured' });
    const r = await db.collection('counters').findOneAndUpdate(
      { _id: 'visits' }, { $inc: { count: 1 } }, { upsert: true, returnDocument: 'after' });
    res.json({ visits: r.count });
  });
  app.post('/notes', async (req, res) => {
    if (!req.body || !req.body.text) return res.status(400).json({ error: 'text required' });
    const doc = { text: String(req.body.text), createdAt: new Date() };
    await db.collection('notes').insertOne(doc);
    res.status(201).json(doc);
  });
  app.get('/notes/count', async (_req, res) => res.json({ count: await db.collection('notes').countDocuments() }));
  app.get('/notes', async (_req, res) => res.json(await db.collection('notes').find().sort({ createdAt: -1 }).limit(50).toArray()));
  return app;
}
module.exports = { createApp };
