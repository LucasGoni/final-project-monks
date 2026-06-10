import { onCall, CallableRequest } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app.js";
import { assertAuthenticated } from "../../shared/auth/assert-authenticated.js";
import { AppError, toHttpsError } from "../../shared/errors/app-error.js";
import { getUserFullName } from "../../shared/users/get-user-full-name.js";
import { canManageAnyDocument } from "../../shared/auth/user-role.js";

// Bloquea un documento cuando un usuario entra en modo edición
// Registra quién lo está editando y cuándo comenzó el bloqueo
export async function lockDocumentLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();
  const fullName = await getUserFullName(db, auth.uid);

  const { documentId } = request.data as { documentId?: string };
  if (!documentId) {
    throw new AppError("invalid-argument", "Falta documentId");
  }

  const docRef = db.collection("documents").doc(documentId);

  await db.runTransaction(async (tx) => {
    const snap = await tx.get(docRef);
    const doc = snap.data();

    if (!doc) {
      throw new AppError("not-found", "Documento no encontrado");
    }

    const userSnap = await tx.get(db.collection("users").doc(auth.uid));
    const userRole = userSnap.data()?.role ?? "";
    const isOwner = doc.ownerId === auth.uid;
    const canBypassOwnership = canManageAnyDocument(userRole);

    if (!isOwner && !canBypassOwnership) {
      throw new AppError("permission-denied", "No tenés permisos para bloquear este documento");
    }

    const lockedAt = doc.lockedAt?.toDate();
    const isExpired = lockedAt && Date.now() - lockedAt.getTime() > 60 * 60 * 1000;

    if (doc.isLocked && !isExpired && doc.lockedByUserId !== auth.uid) {
      throw new AppError("failed-precondition", "Documento en edición por otro usuario");
    }

    tx.update(docRef, {
      isLocked: true,
      lockedByUserId: auth.uid,
      lockedByFullName: fullName,
      lockedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
}

export const lockDocument = onCall(async (request) => {
  try {
    return await lockDocumentLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
