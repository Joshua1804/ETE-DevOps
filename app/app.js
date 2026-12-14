'use strict';
const express = require('express');
const client = require('prom-client');

function createApp() {
  const app = express();
  const votes = { cats: 0, dogs: 0 };
  const version = process.env.APP_VERSION || '1.0.0';
  const banner = process.env.APP_BANNER || 'Cats vs Dogs';

  client.register.clear();
  client.collectDefaultMetrics();
  const httpRequests = new client.Counter({
    name: 'http_requests_total',
    help: 'Total HTTP requests',
    labelNames: ['method', 'route', 'status'],
  });

  app.use(express.json());
  app.use((req, res, next) => {
    res.on('finish', () => {
      const route = req.route ? req.route.path : req.path;
      httpRequests.inc({ method: req.method, route, status: res.statusCode });
    });
    next();
  });

  app.get('/healthz', (_req, res) => res.json({ status: 'ok' }));
  app.get('/api/info', (_req, res) => res.json({ banner, version, host: require('os').hostname() }));
  app.get('/api/votes', (_req, res) => res.json(votes));
  app.post('/api/vote/:choice', (req, res) => {
    const c = req.params.choice;
    if (!(c in votes)) return res.status(400).json({ error: 'choice must be cats or dogs' });
    votes[c] += 1;
    res.json(votes);
  });
  // Simulates heavy load for the monitoring lab: burns CPU for ?ms=
  app.get('/api/burn', (req, res) => {
    const end = Date.now() + Math.min(parseInt(req.query.ms || '500', 10), 10000);
    while (Date.now() < end) { /* busy loop */ }
    res.json({ burned: true });
  });
  app.get('/metrics', async (_req, res) => {
    res.set('Content-Type', client.register.contentType);
    res.end(await client.register.metrics());
  });
  app.use(express.static(__dirname + '/public'));
  return app;
}
module.exports = { createApp };
