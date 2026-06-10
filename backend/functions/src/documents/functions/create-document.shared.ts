import * as admin from 'firebase-admin';
import type { Firestore } from 'firebase-admin/firestore';
import { AppError } from '../../shared/errors/app-error.js';
import { assertCanMutateNode, resolveFolderScope } from './document-mutation-guards.js';

// Lógica compartida para la creación de documentos
// Reutilizada por distintas Cloud Functions que generan documentos
export type DocumentResponsePayload = {
  id: string;
  title: string;
  category: string;
  parentId: string;
  markdownContent: string;
  versionLabel: string;
  createdAtMillis: number;
  createdBy: string;
  updatedAtMillis: number;
  updatedBy: string;
  status: string;
  ownerId: string;
  ownerName: string;
  publishedMarkdownContent: string;
  isLocked: boolean;
  lockedByUserId: string | null;
  lockedByFullName: string | null;
  publishedVersionId: string | null;
  currentVersionId: string;
  versionNumber: number;
};

type CreateDocumentOptions = {
  name: string;
  markdownContent: string;
  parentId?: string;
  category?: string;
  ownerUid: string;
  ownerName: string;
  defaultCategory: string;
};

function normalizeName(name: string): string {
  return name.trim();
}

function normalizeLabel(label: string | undefined): string {
  return (label ?? '').trim();
}

function buildDocumentResponse(
  documentId: string,
  options: CreateDocumentOptions,
  versionId: string,
  nowMillis: number,
  resolvedCategory: string,
): { document: DocumentResponsePayload } {
  const title = normalizeName(options.name);
  const displayName = options.ownerName.trim() || options.ownerUid;

  return {
    document: {
      id: documentId,
      title,
      category: resolvedCategory,
      parentId: options.parentId ?? '',
      markdownContent: options.markdownContent,
      versionLabel: 'v0.0',
      createdAtMillis: nowMillis,
      createdBy: displayName,
      updatedAtMillis: nowMillis,
      updatedBy: displayName,
      status: 'Borrador',
      ownerId: options.ownerUid,
      ownerName: displayName,
      publishedMarkdownContent: '',
      publishedVersionId: null,
      isLocked: false,
      lockedByUserId: null,
      lockedByFullName: null,
      currentVersionId: versionId,
      versionNumber: 0,
    },
  };
}

async function resolveParentFolder(
  tx: admin.firestore.Transaction,
  db: Firestore,
  ownerUid: string,
  parentId: string | undefined,
  isAdmin: boolean,
): Promise<string | undefined> {
  const normalizedParentId = normalizeLabel(parentId);
  if (!normalizedParentId) {
    return undefined;
  }

  const parentRef = db.collection('documents').doc(normalizedParentId);
  const parentSnap = await tx.get(parentRef);

  if (!parentSnap.exists) {
    throw new AppError('not-found', 'Carpeta padre no encontrada');
  }

  const parent = parentSnap.data() ?? {};
  if (!parent.isFolder || parent.isDeleted) {
    throw new AppError('failed-precondition', 'La carpeta padre no está disponible');
  }

  if (resolveFolderScope(parent) === 'shared') {
    throw new AppError(
      'permission-denied',
      'No se pueden crear documentos directamente en carpetas compartidas',
    );
  }

  assertCanMutateNode(parent, ownerUid, isAdmin, 'No tenés permisos para usar esta carpeta');

  return normalizedParentId;
}

export async function createDocumentRecord(
  db: Firestore,
  options: CreateDocumentOptions,
  isAdmin: boolean,
): Promise<{ document: DocumentResponsePayload }> {
  const title = normalizeName(options.name);
  if (!title) {
    throw new AppError('invalid-argument', 'Falta nombre del documento');
  }

  const markdownContent = options.markdownContent;
  const nowMillis = Date.now();
  const docRef = db.collection('documents').doc();
  const versionRef = docRef.collection('versions').doc();

  return await db.runTransaction(async (tx) => {
    const normalizedParentId = await resolveParentFolder(
      tx,
      db,
      options.ownerUid,
      options.parentId,
      isAdmin,
    );

    const resolvedCategory =
      normalizeLabel(options.category) ||
      options.defaultCategory;

    tx.set(docRef, {
      id: docRef.id,
      title,
      category: resolvedCategory,
      parentId: normalizedParentId ?? '',
      markdownContent,
      versionLabel: 'v0.0',
      versionNumber: 0,
      currentVersionId: versionRef.id,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      createdBy: options.ownerName.trim() || options.ownerUid,
      createdByUid: options.ownerUid,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedBy: options.ownerName.trim() || options.ownerUid,
      updatedByUid: options.ownerUid,
      status: 'Borrador',
      ownerId: options.ownerUid,
      ownerName: options.ownerName.trim() || options.ownerUid,
      publishedMarkdownContent: '',
      publishedVersionId: null,
      isLocked: false,
      lockedByUserId: null,
      lockedByFullName: null,
      lockedAt: null,
      isDeleted: false,
    });

    tx.set(versionRef, {
      id: versionRef.id,
      versionNumber: 0,
      versionLabel: 'v0.0',
      markdownContent,
      author: options.ownerName.trim() || options.ownerUid,
      authorUid: options.ownerUid,
      baseVersionId: null,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return buildDocumentResponse(
      docRef.id,
      {
        ...options,
        parentId: normalizedParentId ?? '',
      },
      versionRef.id,
      nowMillis,
      resolvedCategory,
    );
  });
}
