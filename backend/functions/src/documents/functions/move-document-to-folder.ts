import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';
import { getUserFullName } from '../../shared/users/get-user-full-name.js';
import { canManageAnyDocument } from '../../shared/auth/user-role.js';
import {
  assertCanMutateNode,
  assertFolderNode,
  assertNodeNotLockedByAnother,
} from './document-mutation-guards.js';
import { normalizeUserRole } from '../../users/domain/user-profile.js';


// Permite reorganizar documentos dentro del árbol documental
// Actualiza la carpeta padre y la categoría manteniendo las reglas de acceso del sistema
export async function moveDocumentToFolderLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();

  const { documentId, folderId = '', category } = request.data as {
    documentId?: string;
    folderId?: string;
    category?: string;
  };

  const normalizedDocumentId = (documentId ?? '').trim();
  const normalizedFolderId = (folderId ?? '').trim();
  const normalizedCategory = (category ?? '').trim();

  if (!normalizedDocumentId) {
    throw new AppError('invalid-argument', 'Falta documentId');
  }

  const displayName = (await getUserFullName(db, auth.uid)).trim() || auth.uid;
  const documentRef = db.collection('documents').doc(normalizedDocumentId);

  await db.runTransaction(async (tx) => {
    const docSnap = await tx.get(documentRef);
    if (!docSnap.exists) {
      throw new AppError('not-found', 'Documento no encontrado');
    }

    const document = docSnap.data() ?? {};
    if (document.isFolder) {
      throw new AppError('failed-precondition', 'No se puede mover una carpeta');
    }

    if (document.isDeleted) {
      throw new AppError('failed-precondition', 'El documento está eliminado');
    }

    const userSnap = await tx.get(db.collection('users').doc(auth.uid));
    const userRole = userSnap.data()?.role ?? '';
    const canBypassOwnership = canManageAnyDocument(userRole);

    assertCanMutateNode(document, auth.uid, canBypassOwnership, 'No tenés permisos para mover este documento');
    assertNodeNotLockedByAnother(
      document,
      auth.uid,
      normalizeUserRole(userRole) === 'admin',
      'El documento está en edición por otro usuario',
    );

    let resolvedCategory = normalizedCategory;

    if (normalizedFolderId) {
      const folderRef = db.collection('documents').doc(normalizedFolderId);
      const folderSnap = await tx.get(folderRef);

      if (!folderSnap.exists) {
        throw new AppError('not-found', 'Carpeta no encontrada');
      }

      const folder = folderSnap.data() ?? {};
      assertFolderNode(folder, 'La carpeta destino no está disponible');
      if (folder.isDeleted) {
        throw new AppError('failed-precondition', 'La carpeta destino está eliminada');
      }

      assertCanMutateNode(folder, auth.uid, canBypassOwnership, 'No tenés permisos para usar esta carpeta');

      if (!resolvedCategory) {
        resolvedCategory = (folder.title ?? '').toString().trim() || 'Documentación';
      }
    }

    if (!resolvedCategory) {
      resolvedCategory = 'Documentación';
    }

    tx.update(documentRef, {
      parentId: normalizedFolderId,
      category: resolvedCategory,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedBy: displayName,
      updatedByUid: auth.uid,
    });
  });

  return { success: true };
}

export const moveDocumentToFolder = onCall(async (request) => {
  try {
    return await moveDocumentToFolderLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
