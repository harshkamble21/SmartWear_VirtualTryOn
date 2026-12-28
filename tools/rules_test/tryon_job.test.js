const fs = require('fs');
const path = require('path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');

const root = path.resolve(__dirname, '..', '..');
const rules = fs.readFileSync(
  process.env.RULES_PATH || path.join(root, 'firebase', 'firestore.rules'),
  'utf8',
);

function job(overrides = {}) {
  return {
    uid: 'rules-test-user',
    status: 'pending',
    person_url:
      'https://res.cloudinary.com/swffcbyf/image/upload/persons/person.jpg',
    person_public_id: 'persons/person',
    garment_url:
      'https://res.cloudinary.com/swffcbyf/image/upload/smartwear/products/garment.jpg',
    garment_public_id: 'smartwear/products/garment',
    category: 'tops',
    garment_photo_type: 'model',
    num_timesteps: 20,
    guidance_scale: 1.5,
    seed: 42,
    segmentation_free: true,
    created_at: firebase.firestore.FieldValue.serverTimestamp(),
    ...overrides,
  };
}

async function main() {
  const testEnv = await initializeTestEnvironment({
    projectId: 'smartwear-d906d',
    firestore: { rules },
  });
  try {
    if (!firebase.apps.length) {
      firebase.initializeApp({ projectId: 'smartwear-d906d' });
    }
    const db = testEnv.authenticatedContext('rules-test-user').firestore();
    const runId = Date.now().toString();
    for (const steps of [15, 20]) {
      await assertSucceeds(
        db.collection('tryon_jobs').doc(`valid-${steps}-${runId}`).set(job({ num_timesteps: steps })),
      );
      console.log(`JOB ${steps}: PASS`);
    }
    await assertFails(
      db.collection('tryon_jobs').doc(`invalid-steps-${runId}`).set(job({ num_timesteps: 30 })),
    );
    console.log('JOB 30: PASS (rejected)');
    await assertFails(
      db.collection('tryon_jobs').doc(`invalid-category-${runId}`).set(job({ category: 'dresses' })),
    );
    console.log('JOB invalid category: PASS (rejected)');
  } finally {
    await testEnv.cleanup();
  }
}

main().catch((error) => {
  console.error('TRY-ON RULES TEST FAILED');
  console.error(error);
  process.exitCode = 1;
});
