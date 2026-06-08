import { onCall, CallableRequest } from "firebase-functions/v2/https";
import * as admin from "firebase-admin";
import { getAdminFirestore } from "../../core/firebase/admin-app.js";
import { assertAuthenticated } from "../../shared/auth/assert-authenticated.js";
import { AppError, toHttpsError } from "../../shared/errors/app-error.js";
import { getUserFullName } from "../../shared/users/get-user-full-name.js";

export async function sendDocumentToReviewLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();
  const fullName = await getUserFullName(db, auth.uid);

  const { documentId } = request.data as { documentId?: string };
  if (!documentId) {
    throw new AppError("invalid-argument", "Falta documentId");
  }

  const docRef = db.collection("documents").doc(documentId);

  await db.runTransaction(async (tx) => {
    const docSnap = await tx.get(docRef);

    if (!docSnap.exists) {
      throw new AppError("not-found", "Documento no encontrado");
    }

    const doc = docSnap.data()!;

    if (doc.isDeleted) {
      throw new AppError("failed-precondition", "El documento est\u00e1 eliminado");
    }

    if (doc.ownerId !== auth.uid) {
      throw new AppError("permission-denied", "Solo el propietario del documento puede enviarlo a revisi\u00f3n");
    }

    const reviewedVersionId =
      typeof doc.currentVersionId === "string" && doc.currentVersionId.trim() !== ""
        ? doc.currentVersionId
        : null;
    if (!reviewedVersionId) {
      throw new AppError("failed-precondition", "El documento no tiene una versi\u00f3n actual para revisar");
    }

    const reviewedVersionRef = docRef.collection("versions").doc(reviewedVersionId);
    const reviewedVersionSnap = await tx.get(reviewedVersionRef);
    if (!reviewedVersionSnap.exists) {
      throw new AppError("not-found", "La versi\u00f3n enviada a revisi\u00f3n no existe");
    }

    const reviewedVersion = reviewedVersionSnap.data() ?? {};
    const reviewedVersionNumber =
      typeof reviewedVersion.versionNumber === "number"
        ? reviewedVersion.versionNumber
        : null;
    const reviewedVersionLabel =
      typeof reviewedVersion.versionLabel === "string"
        ? reviewedVersion.versionLabel.trim()
        : "";

    if (reviewedVersionNumber === 0 || reviewedVersionLabel === "v0.0") {
      throw new AppError(
        "failed-precondition",
        "El documento todavía no tiene una versión con contenido para enviar a revisión. Guardá los cambios antes de enviarlo.",
      );
    }

    const publishedVersionId =
      typeof doc.publishedVersionId === "string" && doc.publishedVersionId.trim() !== ""
        ? doc.publishedVersionId
        : null;
    const baseVersionId =
      typeof reviewedVersion.baseVersionId === "string" && reviewedVersion.baseVersionId.trim() !== ""
        ? reviewedVersion.baseVersionId
        : null;

    if (
      publishedVersionId !== null &&
      baseVersionId !== null &&
      baseVersionId !== publishedVersionId
    ) {
      throw new AppError(
        "failed-precondition",
        "Esta versi\u00f3n fue creada sobre una publicaci\u00f3n anterior. Revis\u00e1 los cambios antes de enviarla a revisi\u00f3n.",
        {
          code: "stale-base-version",
          reviewedVersionId,
          baseVersionId,
          publishedVersionId,
        },
      );
    }

    const existingReviewsSnap = await tx.get(
      db
        .collection("reviews")
        .where("documentId", "==", documentId)
        .where("status", "==", "Pendiente")
        .limit(1),
    );

    if (!existingReviewsSnap.empty) {
      throw new AppError("failed-precondition", "Ya existe una revisi\u00f3n pendiente");
    }

    const reviewRef = db.collection("reviews").doc();
    tx.set(reviewRef, {
      id: reviewRef.id,
      documentId,
      documentName: doc.title,
      requestedById: auth.uid,
      requestedByFullName: fullName,
      reviewedVersionId,
      status: "Pendiente",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      decidedAt: null,
    });
  });

  return { success: true };
}

export const sendDocumentToReview = onCall(async (request) => {
  try {
    return await sendDocumentToReviewLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
