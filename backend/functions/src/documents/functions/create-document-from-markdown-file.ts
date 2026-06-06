import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { toHttpsError } from '../../shared/errors/app-error.js';
import { getUserFullName } from '../../shared/users/get-user-full-name.js';
import { createDocumentRecord } from './create-document.shared.js';

export async function createDocumentFromMarkdownFileLogic(request: CallableRequest) {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();
  const displayName = (await getUserFullName(db, auth.uid)).trim() || auth.uid;

  const { name, markdownContent, parentId = '', category = 'Guías' } = request.data as {
    name?: string;
    markdownContent?: string;
    parentId?: string;
    category?: string;
  };

  return await createDocumentRecord(
    db,
    {
      name: (name ?? '').trim(),
      markdownContent: markdownContent ?? '',
      parentId,
      category,
      ownerUid: auth.uid,
      ownerName: displayName,
      defaultCategory: 'Guías',
    },
    false,
  );
}

export const createDocumentFromMarkdownFile = onCall(async (request) => {
  try {
    return await createDocumentFromMarkdownFileLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});

