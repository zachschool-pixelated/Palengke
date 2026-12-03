import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const email = process.argv[2]?.trim();
const projectId = process.env.GCLOUD_PROJECT || 'palengkego-20e41';

if (!email) {
  console.error('Usage: npm run grant-admin -- <account-email>');
  process.exitCode = 1;
} else {
  initializeApp({
    credential: applicationDefault(),
    projectId,
  });

  const auth = getAuth();
  const user = await auth.getUserByEmail(email);
  await auth.setCustomUserClaims(user.uid, {
    ...user.customClaims,
    admin: true,
  });
  await getFirestore().collection('users').doc(user.uid).set(
    {
      uid: user.uid,
      email: user.email ?? email,
      displayName: user.displayName ?? '',
      role: 'admin',
      accountStatus: 'active',
    },
    { merge: true },
  );

  console.log(`Granted admin claim to Firebase Auth UID ${user.uid}.`);
  console.log('The account must sign out and back in to refresh its ID token.');
}
