'use strict';

/**
 * Uploads the demo catalog (firebase/seed/seed_data.json) to Firestore.
 *
 *   cd firebase/functions
 *   npm install
 *   gcloud auth application-default login      (or set GOOGLE_APPLICATION_CREDENTIALS)
 *   GCLOUD_PROJECT=<your-project-id> npm run seed
 *
 * Make yourself an admin afterwards by adding "admin" to the `roles` array
 * of your own document in the `users` collection.
 */
const path = require('path');
const fs = require('fs');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

initializeApp();
const db = getFirestore();

const DATE_FIELDS = ['createdAt'];

function revive(doc) {
  const out = { ...doc };
  for (const f of DATE_FIELDS) if (typeof out[f] === 'string') out[f] = new Date(out[f]);
  return out;
}

async function main() {
  const file = path.join(__dirname, '..', '..', 'seed', 'seed_data.json');
  const data = JSON.parse(fs.readFileSync(file, 'utf8'));
  let count = 0;
  for (const [collection, docs] of Object.entries(data)) {
    const entries = Array.isArray(docs) ? docs.map((d) => [d.id, d]) : Object.entries(docs);
    for (let i = 0; i < entries.length; i += 400) {
      const batch = db.batch();
      for (const [id, doc] of entries.slice(i, i + 400)) {
        batch.set(db.collection(collection).doc(id), revive(doc));
        count++;
      }
      await batch.commit();
    }
    console.log(`✓ ${collection}: ${entries.length}`);
  }
  console.log(`Done, ${count} documents written.`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
