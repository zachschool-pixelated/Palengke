# Cloudinary stall photo uploads

PalengkeGo uploads public vendor stall photos to Cloudinary using the unsigned
`palengkego` upload preset in cloud `smbcus4l`. The app stores the returned
secure URL on the stall document. It does not store a Cloudinary API secret in
the app.

Configure the `palengkego` preset in Cloudinary as an unsigned preset. Restrict
it to JPG and PNG images with a 10 MB maximum file size, and use the
`palengkego/stalls` folder. These photos are public marketplace content.

Vendor applications do not upload government IDs or authorization documents.
Admins must verify those documents directly with applicants before approval.
Never send sensitive identity documents through this unsigned preset.

The app no longer uses Firebase Storage. If a legacy stall document contains a
Firebase Storage image path, replacing or removing its photo clears the
Firestore reference but may leave the old object in its bucket. Cloudinary's
unsigned client API cannot securely delete uploaded assets either, so replacing
or removing a Cloudinary photo clears its Firestore reference but leaves the
asset in the Cloudinary media library. The vendor is notified when this happens.
Secure deletion would require a trusted backend using the Cloudinary API secret.

Deploy the updated `firestore.rules` to Firebase before relying on Cloudinary
uploads; the rules allow only HTTPS image URLs from the configured Cloudinary
account.
