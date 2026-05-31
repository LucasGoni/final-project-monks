import type { Firestore } from "firebase-admin/firestore";

export async function getUserFullName(db: Firestore, uid: string): Promise<string> {
  const snap = await db.collection("users").doc(uid).get();
  return (snap.data()?.fullName as string | undefined) ?? "";
}
