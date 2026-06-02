import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { assertAdmin } from '../../shared/auth/assert-admin.js';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';

export async function approveReviewRequestLogic(request: CallableRequest): Promise<{ success: boolean }> {
  await assertAdmin(request);

  const { reviewId } = request.data as { reviewId?: string };
  if (!reviewId) {
    throw new AppError('invalid-argument', 'Falta reviewId');
  }

  const db = getAdminFirestore();
  const reviewRef = db.collection('reviews').doc(reviewId);

  await db.runTransaction(async (tx) => {
    const snap = await tx.get(reviewRef);
    if (!snap.exists) {
      throw new AppError('not-found', 'Review no encontrada');
    }
    const review = snap.data()!;
    if (review.status !== 'Pendiente') {
      throw new AppError('failed-precondition', 'La review ya fue decidida');
    }
    tx.update(reviewRef, {
      status: 'Aprobada',
      decidedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
}

export const approveReviewRequest = onCall(async (request) => {
  try {
    return await approveReviewRequestLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
