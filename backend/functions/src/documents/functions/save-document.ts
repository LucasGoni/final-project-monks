import { onCall, CallableRequest } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app.js";
import { assertAuthenticated } from "../../shared/auth/assert-authenticated.js";
import { AppError, toHttpsError } from "../../shared/errors/app-error.js";
import { getUserFullName } from "../../shared/users/get-user-full-name.js";
import { canManageAnyDocument } from "../../shared/auth/user-role.js";

// Persiste los cambios realizados sobre un documento.
// Mantiene el historial creando una nueva versión en cada guardado.
export async function saveDocumentLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();
  const userName = await getUserFullName(db, auth.uid);

  const {
    documentId,
    markdown,
    releaseLock = false,
    category,
    parentId,
  } = request.data as {
    documentId: string;
    markdown: string;
    releaseLock?: boolean;
    category?: string;
    parentId?: string;
  };

  const docRef = db.collection("documents").doc(documentId);
  const versionRef = docRef.collection("versions").doc();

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
      throw new AppError("permission-denied", "No tenés permisos para editar este documento");
    }

    const lockedAt = doc.lockedAt?.toDate();
    const isExpired = lockedAt && Date.now() - lockedAt.getTime() > 60 * 60 * 1000;

    if (doc.isLocked && !isExpired && doc.lockedByUserId !== auth.uid) {
      throw new AppError("failed-precondition", "Documento en edición");
    }

    let currentVersion =
      typeof doc.versionNumber === "number" ? doc.versionNumber : 1;
    const match = (doc.versionLabel || "").match(/^v(\d+)/);
    if (!doc.versionNumber && match) {
      currentVersion = parseInt(match[1]);
    }

    const nextVersion = currentVersion + 1;
    const versionLabel = `v${nextVersion}.0`;
    const baseVersionId =
      typeof doc.publishedVersionId === "string" && doc.publishedVersionId.trim() !== ""
        ? doc.publishedVersionId
        : null;

    tx.set(versionRef, {
      id: versionRef.id,
      versionNumber: nextVersion,
      versionLabel,
      markdownContent: markdown,
      authorUid: auth.uid,
      author: userName,
      baseVersionId,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    tx.update(docRef, {
      markdownContent: markdown,
      ...(category !== undefined && { category }),
      ...(parentId !== undefined && { parentId }),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedByUid: auth.uid,
      versionNumber: nextVersion,
      versionLabel,
      currentVersionId: versionRef.id,

      ...(releaseLock && {
        isLocked: false,
        lockedByUserId: null,
        lockedByFullName: null,
        lockedAt: null,
      }),
    });
  });

  return { success: true };
}

export const saveDocument = onCall(async (request) => {
  try {
    return await saveDocumentLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
