import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

initializeApp();

/// Expone la instancia compartida de Firebase Auth Admin.
export function getAdminAuth() {
  return getAuth();
}

/// Expone la instancia compartida de Firestore Admin.
export function getAdminFirestore() {
  return getFirestore();
}
