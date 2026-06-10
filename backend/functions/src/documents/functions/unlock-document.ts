import { onCall, CallableRequest } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app.js";
import { assertAuthenticated } from "../../shared/auth/assert-authenticated.js";
import { AppError, toHttpsError } from "../../shared/errors/app-error.js";

// Permite quitar el bloqueo de un documento
// Verifica permisos y actualiza el estado del lock en Firestore
export async function unlockDocumentLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();

  const { documentId } = request.data as { documentId?: string };
  if (!documentId) {
    throw new AppError("invalid-argument", "Falta documentId");
  }

  const docRef = db.collection("documents").doc(documentId);

  await db.runTransaction(async (tx) => {
    const snap = await tx.get(docRef);
    if (!snap.exists) {
      throw new AppError("not-found", "Documento no encontrado");
    }

    const doc = snap.data()!;
    const lockedAt = (doc.lockedAt as admin.firestore.Timestamp | undefined)?.toDate();
    const isExpired = !!lockedAt && Date.now() - lockedAt.getTime() > 60 * 60 * 1000;
    const isOwner = doc.lockedByUserId === auth.uid;

    if (doc.isLocked && !isExpired && !isOwner) {
      throw new AppError("permission-denied", "No podés desbloquear este documento");
    }

    if (!doc.isLocked) {
      return;
    }

    tx.update(docRef, {
      isLocked: false,
      lockedByUserId: null,
      lockedByFullName: null,
      lockedAt: null,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
}

export const unlockDocument = onCall(async (request) => {
  try {
    return await unlockDocumentLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
