import { onCall, CallableRequest } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app.js";
import { assertAuthenticated } from "../../shared/auth/assert-authenticated.js";
import { AppError, toHttpsError } from "../../shared/errors/app-error.js";
import { normalizeUserRole } from "../../users/domain/user-profile.js";
import { assertFolderScopeAccess } from "./document-mutation-guards.js";

export async function deleteDocumentLogic(request: CallableRequest): Promise<{ success: boolean }> {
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

    const userSnap = await tx.get(db.collection("users").doc(auth.uid));
    const userRole = userSnap.data()?.role ?? "";
    const isOwner = doc.ownerId === auth.uid;
    const isAdmin = normalizeUserRole(userRole) === "admin";

    if (doc.isFolder) {
      assertFolderScopeAccess(doc, auth.uid, isAdmin, "No tenés permisos para eliminar esta carpeta");

      const childrenSnap = await tx.get(
        db
          .collection("documents")
          .where("parentId", "==", documentId)
          .where("isDeleted", "==", false),
      );

      if (!childrenSnap.empty) {
        throw new AppError("failed-precondition", "La carpeta tiene contenido y no se puede eliminar");
      }
    } else if (!isOwner && !isAdmin) {
      throw new AppError("permission-denied", "No tenés permisos para eliminar este documento");
    }

    const lockedAt = (doc.lockedAt as admin.firestore.Timestamp | undefined)?.toDate();
    const isExpired = !!lockedAt && Date.now() - lockedAt.getTime() > 60 * 60 * 1000;
    const isLockOwner = doc.lockedByUserId === auth.uid;

    if (doc.isLocked && !isExpired && !isLockOwner && !isAdmin) {
      throw new AppError("failed-precondition", "El documento está en edición por otro usuario");
    }

    if (doc.isDeleted === true) {
      return;
    }

    tx.update(docRef, {
      isDeleted: true,
      deletedBy: auth.uid,
      deletedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });

  return { success: true };
}

export const deleteDocument = onCall(async (request) => {
  try {
    return await deleteDocumentLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
