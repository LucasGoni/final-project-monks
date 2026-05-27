import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app";

export const sendDocumentToReview = onCall(async (request) => {
  const db = getAdminFirestore();

  // ✅ AUTH
  const uid = request.auth?.uid;
  const fullName =
    request.auth?.token?.name ||
    request.auth?.token?.email ||
    "";

  if (!uid) {
    throw new HttpsError("unauthenticated", "Usuario no autenticado");
  }

  // ✅ INPUT
  const { documentId } = request.data as {
    documentId?: string;
  };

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

    // ✅ VALIDAR QUE NO ESTÉ ELIMINADO
    if (doc.isDeleted) {
      throw new HttpsError(
        "failed-precondition",
        "El documento está eliminado"
      );
    }

    // ✅ CHECK REVIEW PENDIENTE
    const existingReviewsSnap = await tx.get(
      db
        .collection("reviews")
        .where("documentId", "==", documentId)
        .where("status", "==", "Pendiente")
        .limit(1)
    );

    if (!existingReviewsSnap.empty) {
      throw new HttpsError(
        "already-exists",
        "Ya existe una revisión pendiente"
      );
    }

    // ✅ CREAR REVIEW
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
