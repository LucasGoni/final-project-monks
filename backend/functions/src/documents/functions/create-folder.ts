import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import * as admin from 'firebase-admin';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { AppError, toHttpsError } from '../../shared/errors/app-error.js';
import { getUserFullName } from '../../shared/users/get-user-full-name.js';
import { normalizeUserRole } from '../../users/domain/user-profile.js';
import {
  assertFolderNode,
  assertFolderScopeAccess,
} from './document-mutation-guards.js';

type FolderScope = 'personal' | 'shared';

function parseFolderScope(value: unknown): FolderScope {
  const normalized = (value ?? '').toString().trim().toLowerCase();
  if (!normalized || normalized === 'personal') {
    return 'personal';
  }
  if (normalized === 'shared') {
    return 'shared';
  }
  throw new AppError('invalid-argument', 'Ámbito de carpeta inválido');
}

export async function createFolderLogic(request: CallableRequest): Promise<{ success: boolean }> {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();

  const { name, parentId = '' } = request.data as {
    name?: string;
    parentId?: string;
    folderScope?: string;
  };

  const folderName = (name ?? '').trim();
  if (!folderName) {
    throw new AppError('invalid-argument', 'Falta nombre de carpeta');
  }

  const parentFolderId = (parentId ?? '').trim();
  const requestedScope = parseFolderScope((request.data as { folderScope?: unknown }).folderScope);
  const displayName = (await getUserFullName(db, auth.uid)).trim() || auth.uid;
  const folderRef = db.collection('documents').doc();

  await db.runTransaction(async (tx) => {
    const userSnap = await tx.get(db.collection('users').doc(auth.uid));
    const userRole = userSnap.data()?.role ?? '';
    const isAdmin = normalizeUserRole(userRole) === 'admin';
    let resolvedScope = requestedScope;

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

      const parentScope = parseFolderScope(parent.folderScope);
      resolvedScope = parentScope;
      assertFolderScopeAccess(parent, auth.uid, isAdmin, 'No tenés permisos para usar esta carpeta');
    } else if (resolvedScope === 'shared' && !isAdmin) {
      throw new AppError('permission-denied', 'Solo un admin puede crear carpetas compartidas');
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
