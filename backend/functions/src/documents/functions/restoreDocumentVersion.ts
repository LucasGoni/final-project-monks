import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app";

export const restoreDocumentVersion = onCall(async (request) => {
  const db = getAdminFirestore();

  // ✅ AUTH
  const uid = request.auth?.uid;

  if (!uid) {
    throw new HttpsError("unauthenticated", "Usuario no autenticado");
  }

  // ✅ INPUT
  const { documentId, versionId } = request.data as {
    documentId?: string;
    versionId?: string;
  };

  if (!documentId || !versionId) {
    throw new HttpsError("invalid-argument", "Faltan parámetros");
  }

  const docRef = db.collection("documents").doc(documentId);
  const versionRef = docRef.collection("versions").doc(versionId);

  await db.runTransaction(async (tx) => {
    const docSnap = await tx.get(docRef);

    if (!docSnap.exists) {
      throw new HttpsError("not-found", "Documento no encontrado");
    }

    const doc = docSnap.data()!;

    // ✅ VALIDAR NO ELIMINADO
    if (doc.isDeleted) {
      throw new HttpsError(
        "failed-precondition",
        "Documento eliminado"
      );
    }

    // ✅ VALIDAR LOCK (igual que save/delete)
    const lockedAt =
      (doc.lockedAt as admin.firestore.Timestamp | undefined)?.toDate();

    const isExpired =
      !!lockedAt &&
      Date.now() - lockedAt.getTime() > 60 * 60 * 1000;

    const isLockOwner = doc.lockedByUserId === uid;

    if (
      doc.isLocked &&
      !isExpired &&
      !isLockOwner
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Documento bloqueado por otro usuario"
      );
    }

    // ✅ TRAER VERSION
    const versionSnap = await tx.get(versionRef);

    if (!versionSnap.exists) {
      throw new HttpsError("not-found", "Versión no encontrada");
    }

    const version = versionSnap.data()!;

    const markdown = version.markdownContent;

    if (!markdown || markdown.trim() === "") {
      throw new HttpsError(
        "failed-precondition",
        "La versión no tiene contenido"
      );
    }

    // ✅ NUEVA VERSION (como saveDocument)
    const newVersionRef = docRef.collection("versions").doc();

    const nextVersionNumber = (doc.versionNumber ?? 1) + 1;

    tx.set(newVersionRef, {
      id: newVersionRef.id,
      versionNumber: nextVersionNumber,
      versionLabel: `v${nextVersionNumber}.0`,
      markdownContent: markdown,
      authorUid: uid,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // ✅ ACTUALIZAR DOCUMENTO
    tx.update(docRef, {
      markdownContent: markdown,
      versionNumber: nextVersionNumber,
      versionLabel: `v${nextVersionNumber}.0`,
      currentVersionId: newVersionRef.id,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedByUid: uid,
    });
  });

  return { success: true };
});
