import { logger } from 'firebase-functions';
import { user } from 'firebase-functions/v1/auth';
import { getAdminFirestore } from '../../core/firebase/admin-app.js';
import { FirestoreUserProfileRepository } from '../../users/data/firestore-user-profile.repository.js';
import { provisionUserProfile } from '../../users/services/provision-user-profile.service.js';

const repository = new FirestoreUserProfileRepository(getAdminFirestore());

/// Provisiona el perfil interno cuando Auth crea un nuevo usuario.
export const onAuthUserCreated = user().onCreate(async (createdUser) => {
  if (!(createdUser.email ?? '').trim()) {
    logger.warn('Skipping auth profile provisioning without email', {
      uid: createdUser.uid,
    });
    return;
  }

  logger.info('Provisioning internal auth profile', { uid: createdUser.uid });
  await provisionUserProfile(repository, createdUser);
});
