'use strict';
const { MongoClient } = require('mongodb');
const { createApp } = require('./app');

const uri = process.env.MONGO_URL || 'mongodb://localhost:27017/notesdb';
const port = process.env.PORT || 3100;

(async () => {
  const client = new MongoClient(uri, { serverSelectionTimeoutMS: 5000 });
  for (let i = 1; ; i++) {            // wait for MongoDB to become available
    try { await client.connect(); break; }
    catch (e) { console.log(`mongo not ready (attempt ${i}): ${e.message}`); if (i >= 20) process.exit(1); await new Promise(r => setTimeout(r, 2000)); }
  }
  createApp(client.db()).listen(port, () => console.log(`visitor-notes listening on ${port}`));
})();
