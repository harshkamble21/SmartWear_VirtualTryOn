const fs = require('fs');
const path = require('path');
const {
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');

const root = path.resolve(__dirname, '..', '..');
const temp = process.env.TEMP || require('os').tmpdir();
const payloadPath = path.join(temp, 'product_payload.json');
const metaPath = path.join(temp, 'product_payload_meta.json');
const rules = fs.readFileSync(
  process.env.RULES_PATH || path.join(root, 'firebase', 'firestore.rules'),
  'utf8',
);

function restoreSentinels(value) {
  if (Array.isArray(value)) return value.map(restoreSentinels);
  if (value === '__SERVER_TS__') {
    return firebase.firestore.FieldValue.serverTimestamp();
  }
  if (value && typeof value === 'object') {
    return Object.fromEntries(
      Object.entries(value).map(([key, entry]) => [key, restoreSentinels(entry)]),
    );
  }
  return value;
}

async function main() {
  const payload = JSON.parse(fs.readFileSync(payloadPath, 'utf8'));
  const meta = JSON.parse(fs.readFileSync(metaPath, 'utf8'));
  if (meta.operation !== 'create' || meta.path !== 'products/{id}') {
    throw new Error('Payload metadata is not a products/{id} create.');
  }

  const testEnv = await initializeTestEnvironment({
    projectId: 'smartwear-d906d',
    firestore: { rules },
  });
  try {
    if (!firebase.apps.length) {
      firebase.initializeApp({ projectId: 'smartwear-d906d' });
    }
    const context = testEnv.authenticatedContext('rules-test-admin', { admin: true });
    const db = context.firestore();
    const runId = Date.now().toString();
    const payloadWithSentinels = restoreSentinels(payload);
    try {
      await assertSucceeds(
        db.collection('products').doc(`test-demo-1-${runId}`).set(payloadWithSentinels),
      );
      console.log('BASE PASS: exact create payload accepted by local rules');
    } catch (error) {
      console.log(`BASE FAIL: ${error.message}`);
    }

    const compactPayload = Object.fromEntries(
      Object.entries(payloadWithSentinels).filter(([key, value]) => {
        if (['imageUrl', 'cloudinaryPublicId', 'createdAt', 'updatedAt', 'images'].includes(key)) {
          return true;
        }
        if (value === '' || (Array.isArray(value) && value.length === 0)) {
          return false;
        }
        return true;
      }),
    );
    try {
      await assertSucceeds(
        db.collection('products').doc(`test-demo-compact-${runId}`).set(compactPayload),
      );
      console.log('COMPACT PASS: omitted empty optional fields accepted');
    } catch (error) {
      console.log(`COMPACT FAIL: ${error.message}`);
    }

    const disabledPayload = { ...compactPayload };
    delete disabledPayload.tryOnEnabled;
    delete disabledPayload.tryOnCategory;
    delete disabledPayload.tryOnGarmentPhotoType;
    delete disabledPayload.tryOnSteps;
    try {
      await assertSucceeds(
        db.collection('products').doc(`test-demo-disabled-${runId}`).set(disabledPayload),
      );
      console.log('DISABLED PASS: product without try-on settings accepted');
    } catch (error) {
      console.log(`DISABLED FAIL: ${error.message}`);
    }

    const minimalPayload = {
      name: 'Manual T-shirt',
      price: 999,
      category: 'tshirts',
      isActive: true,
      isDemoData: false,
      createdAt: firebase.firestore.FieldValue.serverTimestamp(),
      updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
    };
    try {
      await assertSucceeds(
        db.collection('products').doc(`minimal-${runId}`).set(minimalPayload),
      );
      console.log('MINIMAL PASS: required manual product accepted');
    } catch (error) {
      console.log(`MINIMAL FAIL: ${error.message}`);
    }

    const disabledMissingCategory = {
      ...minimalPayload,
      tryOnEnabled: false,
    };
    try {
      await assertSucceeds(
        db.collection('products').doc(`disabled-missing-category-${runId}`).set(
          disabledMissingCategory,
        ),
      );
      console.log('DISABLED MISSING CATEGORY PASS: accepted');
    } catch (error) {
      console.log(`DISABLED MISSING CATEGORY FAIL: ${error.message}`);
    }

    for (const category of ['tshirts', 'shirts', 'jeans', 'trousers', 'dresses', 'hoodies', 'jackets', 'cargo-pants']) {
      const variant = { ...payloadWithSentinels, category };
      try {
        await assertSucceeds(
          db.collection('products').doc(`category-${category}-${runId}`).set(variant),
        );
        console.log(`CATEGORY ${category}: PASS`);
      } catch (error) {
        console.log(`CATEGORY ${category}: FAIL - ${error.message.split('\n')[0]}`);
      }
    }
  } finally {
    await testEnv.cleanup();
  }
}

main().catch((error) => {
  console.error('RULES TEST FAILED');
  console.error(error);
  process.exitCode = 1;
});
