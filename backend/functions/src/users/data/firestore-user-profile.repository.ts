import type { Firestore } from 'firebase-admin/firestore';
import { COLLECTIONS } from '../../config/constants.js';
import type { UserProfile } from '../domain/user-profile.js';
import type { UserProfileRepository } from './user-profile.repository.js';

/// Implementa la persistencia del perfil de usuario usando Firestore.
export class FirestoreUserProfileRepository implements UserProfileRepository {
  constructor(private readonly firestore: Firestore) {}

  /// Busca un perfil interno por uid.
  async findById(uid: string): Promise<UserProfile | null> {
    const snapshot = await this.firestore
      .collection(COLLECTIONS.users)
      .doc(uid)
      .get();

    if (!snapshot.exists) {
      return null;
    }

    return snapshot.data() as UserProfile;
  }

  /// Persiste el documento completo del perfil interno.
  async set(profile: UserProfile): Promise<void> {
    await this.firestore
      .collection(COLLECTIONS.users)
      .doc(profile.uid)
      .set(profile, { merge: true });
  }

  /// Actualiza campos parciales del perfil interno.
  async update(uid: string, data: Partial<UserProfile>): Promise<void> {
    await this.firestore.collection(COLLECTIONS.users).doc(uid).set(data, {
      merge: true,
    });
  }
}
