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
    const reviewedVersionId =
      typeof review.reviewedVersionId === 'string' && review.reviewedVersionId.trim() !== ''
        ? review.reviewedVersionId
        : null;
    if (!reviewedVersionId) {
      throw new AppError(
        'failed-precondition',
        'La solicitud de revisión no tiene una versión asociada. Reenviá el documento a revisión.',
      );
    }

    const reviewedVersionRef = docRef.collection('versions').doc(reviewedVersionId);
    const reviewedVersionSnap = await tx.get(reviewedVersionRef);
    if (!reviewedVersionSnap.exists) {
      throw new AppError(
        'failed-precondition',
        'La versión asociada a la revisión no existe. Reenviá el documento a revisión.',
      );
    }

    const reviewedVersion = reviewedVersionSnap.data() ?? {};
    const markdownContent =
      typeof reviewedVersion.markdownContent === 'string'
        ? reviewedVersion.markdownContent
        : '';
    if (!markdownContent.trim()) {
      throw new AppError(
        'failed-precondition',
        'La versión asociada a la revisión no tiene contenido publicable.',
      );
    }

    // --- writes after all reads ---
    tx.update(reviewRef, {
      status: 'Aprobada',
      decidedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    tx.update(docRef, {
      status: 'Publicado',
      publishedMarkdownContent: markdownContent,
      publishedVersionId: reviewedVersionId,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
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
