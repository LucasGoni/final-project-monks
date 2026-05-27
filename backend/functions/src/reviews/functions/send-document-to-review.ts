import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app.js";

export const sendDocumentToReview = onCall(async (request) => {
  const db = getAdminFirestore();

  const uid = request.auth?.uid;
  const fullName =
    request.auth?.token?.name ||
    request.auth?.token?.email ||
    "";

  if (!uid) {
    throw new HttpsError("unauthenticated", "Usuario no autenticado");
  }

  const { documentId } = request.data as { documentId?: string };
  if (!documentId) {
    throw new HttpsError("invalid-argument", "Falta documentId");
  }

  const docRef = db.collection("documents").doc(documentId);

  await db.runTransaction(async (tx) => {
    const docSnap = await tx.get(docRef);

    if (!docSnap.exists) {
      throw new HttpsError("not-found", "Documento no encontrado");
    }

    const doc = docSnap.data()!;

    if (doc.isDeleted) {
      throw new HttpsError("failed-precondition", "El documento está eliminado");
    }

    // Only the document owner can request a review
    if (doc.ownerId !== uid) {
      throw new HttpsError("permission-denied", "Solo el propietario del documento puede enviarlo a revisión");
    }

    const existingReviewsSnap = await tx.get(
      db
        .collection("reviews")
        .where("documentId", "==", documentId)
        .where("status", "==", "Pendiente")
        .limit(1)
    );

    if (!existingReviewsSnap.empty) {
      throw new HttpsError("failed-precondition", "Ya existe una revisión pendiente");
    }

    const reviewRef = db.collection("reviews").doc();
    tx.set(reviewRef, {
      id: reviewRef.id,
      documentId,
      documentName: doc.title,
      requestedById: uid,
      requestedByFullName: fullName,
      status: "Pendiente",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      decidedAt: null,
    });
  });

  return { success: true };
});
