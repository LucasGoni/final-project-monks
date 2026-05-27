import { onCall, HttpsError } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app";

// ✅ Cloud Function callable
export const saveDocument = onCall(async (request) => {

  const db = getAdminFirestore();

  // ✅ AUTH
  const uid = request.auth?.uid;
  const userName =
    request.auth?.token?.name ||
    request.auth?.token?.email ||
    "";

  if (!uid) {
    throw new HttpsError(
      "unauthenticated",
      "Usuario no autenticado"
    );
  }

  // ✅ INPUT
  const {
    documentId,
    markdown,
    releaseLock = false,
  } = request.data as {
    documentId: string;
    markdown: string;
    releaseLock?: boolean;
  };

  const docRef = db.collection("documents").doc(documentId);
  const versionRef = docRef.collection("versions").doc();

  await db.runTransaction(async (tx) => {

    const snap = await tx.get(docRef);
    const doc = snap.data();

    if (!doc) {
      throw new HttpsError("not-found", "Documento no encontrado");
    }

    // Only the document owner or an admin can save
    const userSnap = await tx.get(db.collection("users").doc(uid));
    const userRole = userSnap.data()?.role ?? "";
    const isOwner = doc.ownerId === uid;
    const isAdmin = userRole === "admin";

    if (!isOwner && !isAdmin) {
      throw new HttpsError("permission-denied", "No tenés permisos para editar este documento");
    }

    const lockedAt = doc.lockedAt?.toDate();

    const isExpired =
      lockedAt &&
      Date.now() - lockedAt.getTime() > 60 * 60 * 1000;

    if (
      doc.isLocked &&
      !isExpired &&
      doc.lockedByUserId !== uid
    ) {
      throw new HttpsError(
        "failed-precondition",
        "Documento en edición"
      );
    }

    let currentVersion = doc.versionNumber || 1;

    const match = (doc.versionLabel || "").match(/^v(\d+)/);
    if (!doc.versionNumber && match) {
      currentVersion = parseInt(match[1]);
    }

    const nextVersion = currentVersion + 1;
    const versionLabel = `v${nextVersion}.0`;

    // ✅ VERSION (🔴 CORRECCIÓN ACÁ)
    tx.set(versionRef, {
      id: versionRef.id,
      versionNumber: nextVersion,
      versionLabel,
      markdownContent: markdown,

      authorUid: uid,
      author: userName, // ✅ 👈 NUEVO CAMPO

      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // ✅ DOCUMENTO
    tx.update(docRef, {
      markdownContent: markdown,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedByUid: uid,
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
});