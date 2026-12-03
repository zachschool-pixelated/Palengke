# Firebase admin setup

The app's admin dashboard is gated by the Firebase Auth custom claim
`admin: true`. Do not grant the claim from Flutter or from a Firestore user
profile. Only run the Admin SDK tool from a trusted machine.

1. In Firebase Console, create the Cloud Firestore database and Storage bucket
   for project `palengkego-20e41`.
2. Deploy the repository's Firestore and Storage rules:

   ```powershell
   firebase.cmd deploy --project palengkego-20e41 --only firestore:rules,storage
   ```

3. Configure trusted local Admin SDK credentials. For example, use
   `gcloud auth application-default login` with an account that can administer
   Firebase Authentication, or set `GOOGLE_APPLICATION_CREDENTIALS` to a
   service-account key stored outside this repository.
4. Install the admin tool dependency and grant the claim to an existing
   Firebase Auth user:

   ```powershell
   Set-Location tools\admin
   npm.cmd install
   npm.cmd run grant-admin -- <account-email>
   ```

5. Sign out of PalengkeGo and sign back in to refresh the ID token.

Vendor application documents are uploaded to private Storage paths and can be
read only by the applicant or an admin. An account can submit one application;
only an admin can approve or reject it. Approval creates the vendor profile and
stall. Rejected applicants must contact an admin; they cannot edit or resubmit.
Firestore starts empty: the old sample stalls were in-memory demo data and are
not copied. The first approved vendor application creates a live stall, and
vendors can then publish products to it.
