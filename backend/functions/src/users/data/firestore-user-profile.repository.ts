import type { Firestore } from 'firebase-admin/firestore';
import { COLLECTIONS } from '../../config/constants.js';
import type { UserProfile } from '../domain/user-profile.js';
import type { UserProfileRepository } from './user-profile.repository.js';

export class FirestoreUserProfileRepository implements UserProfileRepository {
  constructor(private readonly firestore: Firestore) {}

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

  async set(profile: UserProfile): Promise<void> {
    await this.firestore
      .collection(COLLECTIONS.users)
      .doc(profile.uid)
      .set(profile, { merge: true });
  }

  async update(uid: string, data: Partial<UserProfile>): Promise<void> {
    await this.firestore.collection(COLLECTIONS.users).doc(uid).set(data, {
      merge: true,
    });
  }
}
