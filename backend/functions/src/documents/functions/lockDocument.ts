import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app";

export const lockDocument = onCall(async (request) => {

  const db = getAdminFirestore();

  const uid = request.auth?.uid;
  const userName =
    request.auth?.token?.name ||
    request.auth?.token?.email ||
    "";

  if (!uid) {
    throw new HttpsError("unauthenticated", "Usuario no autenticado");
  }

  const { documentId } = request.data as {
    documentId: string;
  };

  const docRef = db.collection("documents").doc(documentId);

  await db.runTransaction(async (tx) => {

    const snap = await tx.get(docRef);
    const doc = snap.data();

    if (!doc) {
      throw new HttpsError("not-found", "Documento no encontrado");
    }

    const lockedAt = doc.lockedAt?.toDate();

    const isExpired =
      lockedAt &&
      Date.now() - lockedAt.getTime() > 60 * 60 * 1000;

    // 🔴 VALIDACIÓN CLAVE
    if (
      doc.isLocked &&
      !isExpired &&
      doc.lockedByUserId !== uid
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Documento en edición por otro usuario"
      );
    }

    // ✅ SET LOCK
    tx.update(docRef, {
      isLocked: true,
      lockedByUserId: uid,
      lockedByFullName: userName,
      lockedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});