import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app";

export const deleteDocument = onCall(async (request) => {
  const db = getAdminFirestore();

  // ✅ AUTH
  const uid = request.auth?.uid;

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
    const snap = await tx.get(docRef);

    if (!snap.exists) {
      throw new HttpsError("not-found", "Documento no encontrado");
    }

    const doc = snap.data()!;

    // ✅ PERMISOS — leer rol desde Firestore (consistente con assertAdmin)
    const userSnap = await tx.get(db.collection("users").doc(uid));
    const userRole = userSnap.data()?.role ?? "";
    const isOwner = doc.ownerId === uid;
    const isAdmin = userRole === "admin";

    if (!isOwner && !isAdmin) {
      throw new HttpsError(
        "permission-denied",
        "No tenés permisos para eliminar este documento"
      );
    }

    // ✅ LOCK VALIDATION (🔥 CLAVE)
    const lockedAt =
      (doc.lockedAt as admin.firestore.Timestamp | undefined)?.toDate();

    const isExpired =
      !!lockedAt &&
      Date.now() - lockedAt.getTime() > 60 * 60 * 1000;

    const isLockOwner = doc.lockedByUserId === uid;

    if (
      doc.isLocked &&
      !isExpired &&
      !isLockOwner &&
      !isAdmin
    ) {
      throw new HttpsError(
        "failed-precondition",
        "El documento está en edición por otro usuario"
      );
    }

    // ✅ IDEMPOTENTE
    if (doc.isDeleted === true) {
      return;
    }

    // ✅ SOFT DELETE
    tx.update(docRef, {
      isDeleted: true,
      deletedBy: uid,
      deletedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});
