import { onCall, CallableRequest } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app.js";
import { assertAuthenticated } from "../../shared/auth/assert-authenticated.js";
import { AppError, toHttpsError } from "../../shared/errors/app-error.js";
import { getUserFullName } from "../../shared/users/get-user-full-name.js";
import { canManageAnyDocument } from "../../shared/auth/user-role.js";

// Cloud Function encargada de restaurar versiones anteriores de un documento.
// Recupera el contenido de una versión seleccionada y genera una nueva versión activa en Firestore.
export async function restoreDocumentVersionLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();
  const userName = await getUserFullName(db, auth.uid);

  const { documentId, versionId } = request.data as { documentId?: string; versionId?: string };
  if (!documentId || !versionId) {
    throw new AppError("invalid-argument", "Faltan parámetros");
  }

  const docRef = db.collection("documents").doc(documentId);
  const versionRef = docRef.collection("versions").doc(versionId);

  await db.runTransaction(async (tx) => {
    const docSnap = await tx.get(docRef);
    if (!docSnap.exists) {
      throw new AppError("not-found", "Documento no encontrado");
    }

    const doc = docSnap.data()!;
    const userSnap = await tx.get(db.collection("users").doc(auth.uid));
    const isOwner = doc.ownerId === auth.uid;
    const canBypassOwnership = canManageAnyDocument(userSnap?.data()?.role ?? "");

    if (!isOwner && !canBypassOwnership) {
      throw new AppError("permission-denied", "No tenés permisos para restaurar este documento");
    }

    if (doc.isDeleted) {
      throw new AppError("failed-precondition", "Documento eliminado");
    }

    const lockedAt = (doc.lockedAt as admin.firestore.Timestamp | undefined)?.toDate();
    const isExpired = !!lockedAt && Date.now() - lockedAt.getTime() > 60 * 60 * 1000;
    const isLockOwner = doc.lockedByUserId === auth.uid;

    if (doc.isLocked && !isExpired && !isLockOwner) {
      throw new AppError("failed-precondition", "Documento bloqueado por otro usuario");
    }

    const versionSnap = await tx.get(versionRef);
    if (!versionSnap.exists) {
      throw new AppError("not-found", "Versión no encontrada");
    }

    const version = versionSnap.data()!;
    const markdown = version.markdownContent;

    if (!markdown || markdown.trim() === "") {
      throw new AppError("failed-precondition", "La versión no tiene contenido");
    }

    const newVersionRef = docRef.collection("versions").doc();
    const nextVersionNumber = (doc.versionNumber ?? 1) + 1;
    const baseVersionId =
      typeof doc.publishedVersionId === "string" && doc.publishedVersionId.trim() !== ""
        ? doc.publishedVersionId
        : null;

    tx.set(newVersionRef, {
      id: newVersionRef.id,
      versionNumber: nextVersionNumber,
      versionLabel: `v${nextVersionNumber}.0`,
      markdownContent: markdown,
      authorUid: auth.uid,
      author: userName,
      baseVersionId,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    tx.update(docRef, {
      markdownContent: markdown,
      versionNumber: nextVersionNumber,
      versionLabel: `v${nextVersionNumber}.0`,
      currentVersionId: newVersionRef.id,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedByUid: auth.uid,
    });
  });

  return { success: true };
}

export const restoreDocumentVersion = onCall(async (request) => {
  try {
    return await restoreDocumentVersionLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
