import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { toHttpsError } from '../../shared/errors/app-error.js';

// Implementa la búsqueda documental del sistema
// Filtra documentos por título o categoría respetando la visibilidad del usuario
function formatTimestamp(timestamp: admin.firestore.Timestamp | null | undefined): string {
  if (!timestamp) {
    return '';
  }

  const date = timestamp.toDate();
  const day = String(date.getDate()).padStart(2, '0');
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const year = date.getFullYear();
  const hours = String(date.getHours()).padStart(2, '0');
  const minutes = String(date.getMinutes()).padStart(2, '0');

  return `${day}/${month}/${year} ${hours}:${minutes}`;
}

export async function searchDocumentsLogic(
  request: CallableRequest,
): Promise<{ items: Array<Record<string, unknown>> }> {
  const auth = assertAuthenticated(request);
  const query = (request.data?.query ?? '').toString().trim().toLowerCase();

  if (!query) {
    return { items: [] };
  }

  const db = getAdminFirestore();
  const documentsCollection = db.collection('documents');

  const [ownedDocsSnap, publishedDocsSnap] = await Promise.all([
    documentsCollection
      .where('ownerId', '==', auth.uid)
      .where('isDeleted', '==', false)
      .get(),
    documentsCollection
      .where('status', '==', 'Publicado')
      .where('isDeleted', '==', false)
      .get(),
  ]);

  const mergedDocs = new Map<string, admin.firestore.QueryDocumentSnapshot<admin.firestore.DocumentData>>();

  for (const doc of ownedDocsSnap.docs) {
    mergedDocs.set(doc.id, doc);
  }

  for (const doc of publishedDocsSnap.docs) {
    mergedDocs.set(doc.id, doc);
  }

  const results: Array<Record<string, unknown>> = [];

  for (const doc of mergedDocs.values()) {
    const data = doc.data();
    const title = (data.title ?? '').toString().toLowerCase();
    const category = (data.category ?? '').toString().toLowerCase();

    if (!title.includes(query) && !category.includes(query)) {
      continue;
    }

    results.push({
      id: doc.id,
      title: data.title ?? 'Sin título',
      category: data.category ?? 'Documentación',
      parentId: data.parentId ?? '',
      updatedAt: formatTimestamp(data.updatedAt as admin.firestore.Timestamp | undefined),
      updatedBy: data.updatedBy ?? '',
      ownerId: data.ownerId ?? '',
      ownerName: data.ownerName ?? '',
      isLocked: data.isLocked ?? false,
      lockedByUserId: data.lockedByUserId ?? null,
      lockedByFullName: data.lockedByFullName ?? null,
    });
  }

  return { items: results };
}

export const searchDocuments = onCall(async (request) => {
  try {
    return await searchDocumentsLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
