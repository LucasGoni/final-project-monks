import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { assertAdmin } from '../../shared/auth/assert-admin.js';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';

export async function rejectReviewRequestLogic(request: CallableRequest): Promise<{ success: boolean }> {
  await assertAdmin(request);

  const { reviewId } = request.data as { reviewId?: string };
  if (!reviewId) {
    throw new AppError('invalid-argument', 'Falta reviewId');
  }

  const db = getAdminFirestore();
  const reviewRef = db.collection('reviews').doc(reviewId);

  await db.runTransaction(async (tx) => {
    // --- reads first ---
    const snap = await tx.get(reviewRef);
    if (!snap.exists) {
      throw new AppError('not-found', 'Review no encontrada');
    }
    const review = snap.data()!;
    if (review.status !== 'Pendiente') {
      throw new AppError('failed-precondition', 'La review ya fue decidida');
    }

    const documentId: string | undefined = review.documentId;
    if (!documentId) {
      throw new AppError('invalid-argument', 'La review no tiene documentId');
    }
    const docRef = db.collection('documents').doc(documentId);
    const docSnap = await tx.get(docRef);
    if (!docSnap.exists) {
      throw new AppError('not-found', 'Documento no encontrado');
    }

    // --- writes after all reads ---
    tx.update(reviewRef, {
      status: 'Rechazada',
      decidedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    // 'Rechazado' is masculine (el documento); reviews use 'Rechazada' (la revisión)
    tx.update(docRef, {
      status: 'Rechazado',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
}

export const rejectReviewRequest = onCall(async (request) => {
  try {
    return await rejectReviewRequestLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
