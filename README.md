# Dairy Farm Inventory (Flutter)

This app now supports:

- Firebase Authentication login
- Role-based access (`owner` and `servant`)
- Owner-only setup and reports
- Servant-only daily entry
- Owner creating servant accounts from inside app
- English + Urdu language support

## Role Access Rules

- Owner/Admin:
  - Setup tab
  - Reports tab
  - Create servant login accounts
- Servant:
  - Daily Entry tab only
  - No setup data visibility
  - No reports visibility

## Urdu Support

- App supports English and Urdu UI.
- Language can be changed from app bar language menu.

## Firebase Setup

1. Create Firebase project.
2. Enable Authentication > Email/Password.
3. Enable Cloud Firestore.
4. Run in project root:
   ```bash
   flutterfire configure
   ```
5. Deploy Firestore rules:
   ```bash
   firebase deploy --only firestore:rules
   ```

## Vercel Backend (Create Servant Account)

This repo now includes a Vercel backend at `vercel_backend/api/create-servant.js`.

The Flutter app sends the signed-in owner's Firebase ID token to this endpoint.
The Vercel function verifies that token with the Firebase Admin SDK, confirms the
caller is an active `owner` or `admin`, creates the servant Auth user, and writes
the `users/{uid}` Firestore role document.

Firebase Console checklist:

1. Open project `dairyapp-dfb13` in Firebase Console.
2. Authentication:
   - Enable `Email/Password`.
3. Firestore:
   - Create the database.
   - Deploy `firestore.rules`.
4. Service Account:
   - Go to `Project settings` > `Service accounts`.
   - Click `Generate new private key`.
   - Keep that JSON file private and do not commit it.
5. First owner:
   - Sign in with the owner account.
   - Ensure `users/{uid}` exists with:
     - `role: "owner"` or `role: "admin"`
     - `active: true`

Vercel deploy steps:

```bash
cd vercel_backend
npm install
```

Then create a new Vercel project with `vercel_backend` as the root directory and
add these environment variables from the Firebase service-account JSON:

- `FIREBASE_PROJECT_ID`
- `FIREBASE_CLIENT_EMAIL`
- `FIREBASE_PRIVATE_KEY`

After Vercel deploys, start the Flutter app with:

```bash
flutter run --dart-define=CREATE_SERVANT_API_URL=https://your-project.vercel.app/api/create-servant
```

If `CREATE_SERVANT_API_URL` is missing, servant-account creation is intentionally disabled
with a clear setup error.

## First Owner Bootstrap

If the signed-in email is `shahbazfareedchishti@gmail.com` and no role doc exists,
the app auto-creates `users/{uid}` as the first owner on login.

Important:

1. Keep Firestore rules in sync by deploying `firestore.rules`.
2. Ensure Email/Password auth is enabled.

## Run

```bash
flutter pub get
flutter run
```

## Notes

Current inventory/log repository in app is still in-memory for MVP workflow.

- `lib/services/dairy_service.dart`
- `lib/data/in_memory_dairy_repository.dart`

If you want, next step is migrating inventory/log data itself to Firestore collections.
# Dairy_Inventory
