import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAdmin } from '../../shared/auth/assert-admin.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';
import { getUserFullName } from '../../shared/users/get-user-full-name.js';
import { canManageAnyDocument } from '../../shared/auth/user-role.js';
import {
  assertCanMutateNode,
  assertFolderNode,
  FolderScope,
  resolveFolderScope,
} from './document-mutation-guards.js';

// Crea carpetas personales o compartidas dentro del árbol documental.
// Aplica validaciones de permisos y estructura antes de persistir los datos.
function normalizeFolderScope(value: unknown): FolderScope {
  return value === 'shared' ? 'shared' : 'personal';
}

export async function createFolderLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();

  const { name, parentId = '', folderScope: requestedScope } = request.data as {
    name?: string;
    parentId?: string;
    folderScope?: string;
  };

  const folderName = (name ?? '').trim();
  if (!folderName) {
    throw new AppError('invalid-argument', 'Falta nombre de carpeta');
  }

  const parentFolderId = (parentId ?? '').trim();
  let resolvedScope = normalizeFolderScope(requestedScope);

  if (resolvedScope === 'shared') {
    await assertAdmin(request);
  }

  const displayName = (await getUserFullName(db, auth.uid)).trim() || auth.uid;
  const folderRef = db.collection('documents').doc();

  await db.runTransaction(async (tx) => {
    const userSnap = await tx.get(db.collection('users').doc(auth.uid));
    const userRole = userSnap.data()?.role ?? '';
    const canBypassOwnership = canManageAnyDocument(userRole);

    if (parentFolderId) {
      const parentRef = db.collection('documents').doc(parentFolderId);
      const parentSnap = await tx.get(parentRef);

      if (!parentSnap.exists) {
        throw new AppError('not-found', 'Carpeta padre no encontrada');
      }

      const parent = parentSnap.data() ?? {};
      assertFolderNode(parent, 'La carpeta padre no está disponible');
      if (parent.isDeleted) {
        throw new AppError('failed-precondition', 'La carpeta padre está eliminada');
      }

      const parentScope = resolveFolderScope(parent);
      if (resolvedScope !== parentScope) {
        throw new AppError(
          'invalid-argument',
          'El alcance de la carpeta debe coincidir con su carpeta padre',
        );
      }

      assertCanMutateNode(parent, auth.uid, canBypassOwnership, 'No tenés permisos para usar esta carpeta');
    }

    tx.set(folderRef, {
      id: folderRef.id,
      title: folderName,
      isFolder: true,
      parentId: parentFolderId,
      folderScope: resolvedScope,
      isDeleted: false,
      ownerId: auth.uid,
      ownerName: displayName,
      createdBy: displayName,
      createdByUid: auth.uid,
      updatedBy: displayName,
      updatedByUid: auth.uid,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      isLocked: false,
      lockedByUserId: null,
      lockedByFullName: null,
      lockedAt: null,
    });
  });

  return { success: true };
}

export const createFolder = onCall(async (request) => {
  try {
    return await createFolderLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});
