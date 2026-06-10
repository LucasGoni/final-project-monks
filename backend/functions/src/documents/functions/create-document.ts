import { onCall, CallableRequest } from 'firebase-functions/v2/https';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { assertAuthenticated } from '../../shared/auth/assert-authenticated.js';
import { toHttpsError } from '../../shared/errors/app-error.js';
import { getUserFullName } from '../../shared/users/get-user-full-name.js';
import { createDocumentRecord } from './create-document.shared.js';

// Cloud Function para crear documentos nuevos desde la aplicación
// Valida autenticación y delega la creación real a createDocumentRecord
export async function createDocumentLogic(request: CallableRequest) {
  const auth = assertAuthenticated(request);
  const db = getAdminFirestore();
  const displayName = (await getUserFullName(db, auth.uid)).trim() || auth.uid;

  const { name, parentId = '', category = 'Documentación' } = request.data as {
    name?: string;
    parentId?: string;
    category?: string;
  };

  return await createDocumentRecord(
    db,
    {
      name: (name ?? '').trim(),
      markdownContent: `# ${(name ?? '').trim()}\n\nEmpezá a escribir acá.`,
      parentId,
      category,
      ownerUid: auth.uid,
      ownerName: displayName,
      defaultCategory: 'Documentación',
    },
    false,
  );
}

export const createDocument = onCall(async (request) => {
  try {
    return await createDocumentLogic(request);
  } catch (error) {
    throw toHttpsError(error);
  }
});

