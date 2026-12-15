const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('Seed only the local emulator. Set FIRESTORE_EMULATOR_HOST.');
initializeApp({ projectId: process.env.GCLOUD_PROJECT || 'demo-cloud-quest' });
getFirestore().doc('challenges/today').set({
  title: 'Plan a focused study session',
  prompt: 'Choose one topic, set a 20-minute timer, and write down one question to investigate.'
}).then(() => process.stdout.write('Seeded challenges/today\n'));
