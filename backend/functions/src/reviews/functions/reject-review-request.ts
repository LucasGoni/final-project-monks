import { onCall, HttpsError } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { assertAdmin } from '../../shared/auth/assert-admin.js';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { toHttpsError } from '../../shared/errors/app-error.js';

export const rejectReviewRequest = onCall(async (request) => {
  try {
    await assertAdmin(request);

    const { reviewId } = request.data as { reviewId?: string };
    if (!reviewId) {
      throw new HttpsError('invalid-argument', 'Falta reviewId');
    }

    const db = getAdminFirestore();
    const reviewRef = db.collection('reviews').doc(reviewId);

    await db.runTransaction(async (tx) => {
      const snap = await tx.get(reviewRef);
      if (!snap.exists) {
        throw new HttpsError('not-found', 'Review no encontrada');
      }
      const review = snap.data()!;
      if (review.status !== 'Pendiente') {
        throw new HttpsError('failed-precondition', 'La review ya fue decidida');
      }
      tx.update(reviewRef, {
        status: 'Rechazada',
        decidedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    });

    return { success: true };
  } catch (error) {
    throw toHttpsError(error);
  }
});
