import { logger } from 'firebase-functions';
import { user } from 'firebase-functions/v1/auth';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { FirestoreUserProfileRepository } from '../../users/data/firestore-user-profile.repository.js';
import { archiveUserProfile } from '../../users/services/provision-user-profile.service.js';

const repository = new FirestoreUserProfileRepository(getAdminFirestore());

/// Desactiva el perfil interno cuando Auth elimina un usuario.
export const onAuthUserDeleted = user().onDelete(async (deletedUser) => {
  logger.info('Archiving internal auth profile', { uid: deletedUser.uid });
  await archiveUserProfile(repository, deletedUser.uid);
});
