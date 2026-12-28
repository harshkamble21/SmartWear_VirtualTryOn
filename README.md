# SmartWear — Firebase FASHN VTON

> **Start here for code navigation:** [docs/architecture/FILE_MAP.md](docs/architecture/FILE_MAP.md)

SmartWear is a Flutter Android virtual try-on app with a Firestore-backed clothing catalogue. Try-on inputs and generated results are stored on Cloudinary; one FASHN VTON 1.5 worker on Harsh's laptop processes jobs from Firestore. The phone does not connect to that laptop directly.

## Architecture

- `lib/core/`: app routing, theme, and Firebase readiness.
- `lib/features/catalog/`: Firestore product model, active catalogue stream, search/category filters, product detail, and garment selection.
- `lib/features/admin/`: custom-claim-gated management UI, product editing/validation, and explicit demo seed action.
- `lib/features/try_on/`: person-photo selection, image validation/compression, person-image Cloudinary upload, Firestore job submission, and status flow. The selected product's saved Cloudinary URL and public ID are used directly as the garment input. Product categories map to FASHN's `tops`, `bottoms`, and `one-pieces`.
- `lib/features/results/`: actual generated Cloudinary result images; no generated result is mocked.
- Results include a Firestore history lookup for the current Firebase UID, allowing a user to reopen and redownload recent jobs after an app restart.
- `backend/tryon_worker/tryon_worker.py`: single-worker Firestore job processor. It preserves the existing FASHN pipeline. `fashn_vton` is external and not vendored.
- `firestore.rules`: client access rules. Product writes require an admin custom claim; the worker's job status updates are never client-writable.

The product catalogue is read live from the `products` Firestore collection, so admin edits appear without a Dart rebuild. Product images are uploaded to Cloudinary from the admin editor; product cards only download/render the saved URL and never re-upload. Broken or missing image URLs show a local illustration fallback. These illustrations are for browsing only and are not uploaded to FASHN. Products without a saved Cloudinary image and public ID cannot be used for try-on.

## Firebase setup

FlutterFire has generated `lib/firebase_options.dart` for the Android app. If you change Firebase projects or register additional platforms, run `flutterfire configure` again. Set up Firestore, Auth, and the rules as described in [SETUP_FIREBASE.md](docs/setup/SETUP_FIREBASE.md).

Enable:

- Email/password Authentication for customer accounts and administrator accounts.
- Anonymous Authentication for the existing try-on workflow.
- Cloud Firestore for `products` and `tryon_jobs`.
- Cloudinary for try-on inputs, results, and product images. Firebase Storage is no longer used by the app's try-on workflow.

Publish [firestore.rules](firebase/firestore.rules). Do not use open/test rules. Product reads are available for active products; write, delete, and inactive-product reads require the `admin: true` custom claim. The existing [storage.rules](firebase/storage.rules) file is not used by this workflow; do not create or enable a Firebase Storage bucket solely for try-on.

Customers and administrators use the same sign-in screen. After sign-in, SmartWear checks the server-assigned Firebase `admin: true` custom claim and routes authorized administrators to product management; all other accounts receive customer access only. The profile provides sign-out. Creating a regular customer account does not grant administrator access.

## Product catalogue and first seed

1. Provision an administrator securely using the procedure in [SETUP_FIREBASE.md](docs/setup/SETUP_FIREBASE.md). No account can grant itself the claim.
2. Run the app and sign in with the authorized email/password account using the regular **Sign in** screen. SmartWear checks the refreshed custom claim and opens the Admin Panel only for authorized administrators.
3. Choose **Seed 10 demo products** once. It creates only missing stable IDs and never overwrites existing product documents. Running it again reports no changes when all IDs exist.
4. The seeded entries are marked `isDemoData: true`; ratings and review counts start at zero. The sample product names/descriptions and local image illustrations are not customer reviews or real product photos.
5. Add/edit products in the Admin Panel. Set a hosted HTTP(S) image URL or leave it blank to use a fallback. Editing product data/images does not require rebuilding the app.

Product documents contain:

```json
{
  "name": "Everyday Cotton Tee",
  "price": 799,
  "category": "tshirts",
  "description": "A relaxed cotton tee for everyday styling.",
  "imageUrl": "",
  "rating": 0,
  "reviewCount": 0,
  "isActive": true,
  "isDemoData": true,
  "cloudinaryPublicId": "",
  "createdAt": "Firestore timestamp",
  "updatedAt": "Firestore timestamp"
}
```

Supported category keys are `tshirts`, `shirts`, `jeans`, `trousers`, `dresses`, `hoodies`, `jackets`, and `cargo-pants`. They map respectively to FASHN's supported categories: tops, tops, bottoms, bottoms, one-pieces, tops, tops, and bottoms.

## Secure administrator authorization

Firestore rules check the Firebase Authentication custom claim `admin == true`; hiding the Admin Panel button is not security. The Flutter app has no code path that can assign this claim. Never ship a service-account key or private upload credential in the app.

The initial administrator must be created as an Email/Password user in Firebase Console, then authorized from a trusted private machine using the Firebase Admin SDK. See [SETUP_FIREBASE.md](docs/setup/SETUP_FIREBASE.md) for commands to grant and revoke the claim. Store the service-account JSON outside this repository and set `GOOGLE_APPLICATION_CREDENTIALS` only in that secure shell. After claim changes, sign in again or refresh the ID token.

## Cloudinary product images

The app is configured with cloud name `swffcbyf` and the unsigned preset `smartwear_products` in [cloudinary_config.dart](./lib/core/config/cloudinary_config.dart). The cloud name and unsigned preset name are public configuration values, not credentials. Product images, try-on inputs, and generated results use the preset's configured asset folder. Because the preset disallows caller-specified public IDs, Cloudinary generates unique public IDs; the app and worker store the returned IDs and validate them against their HTTPS delivery URLs. The app does not include a Cloudinary API secret or private key.

Flutter uses `smartwear_products` for product images and try-on inputs; the worker uses the same preset for generated results. Both omit the `public_id` parameter to comply with the preset's **Disallow public id** setting. In Cloudinary Console, configure the preset's asset folder and appropriate format, file-size, and overwrite restrictions. App-side validation enforces 10 MB for product images and 8 MB for try-on images/results, but unsigned uploads are public and these client limits are not upload authorization.

**Critical privacy limitation: unsigned try-on uploads are not authenticated.** Person photos and generated results may be publicly accessible and remain in Cloudinary. The selected product image is already stored there by the admin. Firebase Authentication and Firestore rules protect job creation and job data, but they cannot stop someone from calling the public Cloudinary unsigned preset directly. Admin UI authorization also does not secure this preset. Do not use sensitive/private photos; use this only for controlled development/testing. Preset restrictions limit format, size, and destination but do not guarantee protection against unauthorized uploads or quota abuse. A trusted authenticated signing/upload backend is needed before production use; this project does not currently include one. Monitor Cloudinary usage.

The worker downloads only HTTPS Cloudinary assets from the configured cloud, runs the existing FASHN pipeline, uploads the actual JPEG result, and writes `result_url`/`result_public_id` to Firestore. The worker does not delete input or result assets because unsigned uploads provide no secure deletion capability. Assets may persist and accumulate; clean them up manually in Cloudinary or add a protected backend deletion/retention process later. Old pending jobs created with Firebase Storage paths are not compatible: submit fresh jobs after deploying the matching app, Firestore rules, and worker.

Try-on history is scoped to the active Firebase Authentication UID. Anonymous accounts are not guaranteed to survive uninstalling app data or switching devices; for reliable history across installs/devices, users must use a stable signed-in account and jobs must have been created under that same UID. Existing jobs created under a different UID are intentionally not exposed by the rules.

## Flutter development and tests

From `D:\Projects\SmartWear`:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d <device-id>
flutter build apk --debug
```

The debug APK is written to `build\app\outputs\flutter-apk\app-debug.apk`.

## Run the FASHN worker

Follow [SETUP_FIREBASE.md](docs/setup/SETUP_FIREBASE.md) for Windows/Conda commands. Run the worker in the existing FASHN environment and repository. Stop `tryon_api.py` first; do not load two model copies. On the 4 GB GPU, `TRYON_DEVICE=cpu` avoids CUDA model loading but can be slower and needs adequate RAM.

## Verification limits

Automated Flutter tests cover product parsing, model-category mapping, Cloudinary request/response behavior, admin-claim decision logic, form validation, catalogue rendering, and existing try-on states. Firebase security rules must be published in the correct project and tested there. This workspace cannot verify production Firebase permissions, Cloudinary preset restrictions/quota, actual worker inference, GPU use, or phone-to-Firebase operation.

### Note: This repository is a public architecture & code showcase. Local AI model weights (fashnvton), production Firebase credentials, and selected internal modules are omitted for security and IP protection

## 📱 Project Preview

Explore the SmartWear application through the following screenshots, showcasing its user interface, product browsing experience, and AI-powered virtual try-on functionality.

### 🔐 Login Screen
Secure user authentication for accessing the SmartWear application.

<img src="screenshots/login.png" width="300">

### 🏠 Home Screen
Browse the clothing catalogue and discover available products.

<img src="screenshots/dashboard.png" width="300">

### 👕 Product Details
Explore individual clothing items and view their details before selecting garments.

<p>
<img src="screenshots/product1.png" width="250">
<img src="screenshots/product2.png" width="250">
<img src="screenshots/product3.png" width="250">
</p>

### ❤️ Saved Products
Save and revisit your favourite clothing items.

<img src="screenshots/like.png" width="300">

### 🛍️ Order Placed
View the order confirmation screen after placing an order.

<img src="screenshots/order.png" width="300">

### 👤 User Profile
Access your account information and profile options.

<img src="screenshots/profile.png" width="300">

### 🎬 Reel Style
Explore the reel-style clothing presentation interface.

<img src="screenshots/reelstyle.png" width="300">

### ✨ AI Virtual Try-On
Upload a person image, select a garment, and submit it for AI-powered virtual try-on processing using FASHN VTON 1.5.

<img src="screenshots/tryon.png" width="300">

### 🪄 Generated Try-On Result
View the AI-generated virtual try-on result.

<img src="screenshots/result.png" width="300">