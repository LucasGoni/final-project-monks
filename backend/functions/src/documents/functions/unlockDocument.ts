import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app";

export const unlockDocument = onCall(async (request) => {
  const db = getAdminFirestore();

  // ✅ AUTH
  const uid = request.auth?.uid;

  if (!uid) {
    throw new HttpsError("unauthenticated", "Usuario no autenticado");
  }

  // ✅ INPUT VALIDATION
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

    // ✅ TIPADO SEGURO
    const lockedAt = (doc.lockedAt as admin.firestore.Timestamp | undefined)?.toDate();

    const isExpired =
      !!lockedAt &&
      Date.now() - lockedAt.getTime() > 60 * 60 * 1000;

    const isOwner = doc.lockedByUserId === uid;

    // ✅ VALIDACIÓN PRINCIPAL
    if (doc.isLocked && !isExpired && !isOwner) {
      throw new HttpsError(
        "permission-denied",
        "No podés desbloquear este documento"
      );
    }

    // ✅ SI YA ESTÁ DESBLOQUEADO → NO HACER NADA (idempotente)
    if (!doc.isLocked) {
      return;
    }

    // ✅ UNLOCK
    tx.update(docRef, {
      isLocked: false,
      lockedByUserId: null,
      lockedByFullName: null,
      lockedAt: null,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
});