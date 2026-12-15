const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { makeCoach } = require('./questCoach');

initializeApp();
const db = getFirestore();

exports.completeToday = onCall(async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  if (request.data?.challengeId !== 'today') {
    throw new HttpsError('invalid-argument', 'Unknown challenge.');
  }
  const ref = db.doc(`users/${request.auth.uid}/progress/today`);
  return db.runTransaction(async (tx) => {
    const existing = await tx.get(ref);
    if (existing.exists) {
      const { completed, points, badgeId } = existing.data();
      return { completed, points, badgeId, alreadyCompleted: true };
    }
    const challenge = await tx.get(db.doc('challenges/today'));
    if (!challenge.exists) throw new HttpsError('failed-precondition', 'Challenge unavailable.');
    const reward = { completed: true, points: 10, badgeId: 'first-quest' };
    tx.set(ref, { ...reward, completedAt: FieldValue.serverTimestamp() });
    return { ...reward, alreadyCompleted: false };
  });
});

exports.askQuestCoach = onCall(makeCoach(db));
