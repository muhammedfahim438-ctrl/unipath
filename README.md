# UniPath - NASC College Counselling and Wellness App

UniPath is a Flutter app for NASC College students to access counselling, wellness resources, learning-style and cognitive assessments, appointments, and feedback.

## Quick start

```bash
flutter pub get
flutter run
```

- Firebase project: `unipath-nasc`
- Android/iOS application ID: `com.example.unipath`
- Full architecture and schema: `CLAUDE.md`
- Security review: `SECURITY_ANALYSIS.md`

## Current features

- Brevo email OTP sign-in for students, exchanged for a Firebase custom-token session
- Firebase Email/Password sign-in for admins only
- Legacy Firebase phone OTP sign-in for existing students
- Fail-closed admin sign-in backed by `admin_users/{email}` roles
- Learning-style and cognitive quizzes
- Appointment booking with PII-free availability slots
- Student feedback and thoughts feed
- Rule-based chatbot support (no Gemini/Vertex usage)
- Admin dashboard, analytics, appointment management, question management, CSV workflows
- Firebase Crashlytics, Analytics, and App Check (Spark-compatible)

## Firebase setup

The app uses only Spark/free features. Do not enable Blaze, Cloud Functions deployment, Cloud Scheduler, Gemini, or Vertex AI for this project.

### Already wired in code

- Firebase Auth: Brevo OTP custom tokens for students, Email/Password for admins, legacy Phone Auth
- Cloud Firestore with deployed `firestore.rules` and `firestore.indexes.json`
- Firebase Cloud Messaging
- Firebase Crashlytics
- Firebase Analytics
- Firebase App Check on Android/iOS

### Required Firebase Console steps

1. **Authentication → Sign-in method**
   - Keep **Email/Password** enabled for admin accounts. Students do not enter a password.
   - Do not enable **Email link (passwordless sign-in)**; the app does not send Firebase sign-in links.
   - Keep **Phone** enabled only while legacy phone users still need access.

2. **Authentication → Settings → Authorized domains**
   - Authorise `unipath-nasc.firebaseapp.com`.
   - Authorise `localhost` and `127.0.0.1` for local testing.
   - Authorise every deployed hosting domain that uses Firebase Auth.

3. **Student email verification**
   - The Brevo OTP service marks the Firebase Auth user `emailVerified` and mints a custom token with `email` and `email_verified` developer claims.
   - `AuthService.signInWithBrevoToken()` signs in with that token and fails closed if the verified email is missing.
   - Firestore rules independently require `request.auth.token.email_verified == true` before profile writes.

4. **Admin bootstrap**
   - Create an Email/Password Firebase Auth user and verify its email.
   - Create a Firestore document:
     - Collection: `admin_users`
     - Document ID: lowercase admin email
     - Fields: `email` (lowercase email), `role: 'admin'`, `active: true`
   - Without this role document, admin login is denied.

5. **App Check**
   - Register the Android app and add the release signing certificate SHA-256.
   - Enable Play Integrity for Android release builds.
   - Enable App Attest/DeviceCheck for Apple release builds.
   - Debug builds use debug providers.
   - App Check is not activated on web.

6. **Cognitive questions**
   - Seed/read `cognitive_questions` from the admin screen or Firebase Console.
   - Students cannot create questions; the quiz shows an empty-state message if none exist.

## Brevo OTP service

The Flutter client calls `https://unipath-otp.vercel.app/api/send-otp` and `/api/verify-otp`. The serverless functions live in `unipath-otp/` and are deployed separately from the app. `GET /api/health` reports the deployed service version and boolean configuration status; a 404 means the live endpoint is still an older deployment.

Required Vercel environment variables:

| Variable | Purpose |
|---|---|
| `FIREBASE_SERVICE_ACCOUNT_KEY` | Service-account JSON with Firebase Auth Admin and Firestore access. Either raw JSON or base64-encoded JSON is accepted. |
| `BREVO_API_KEY` | Brevo API key used to send the code. |
| `OTP_HASH_SECRET` | HMAC secret of at least 32 characters. Rotating it invalidates outstanding codes. |

Optional variables: `OTP_ALLOWED_ORIGINS` (comma-separated extra browser origins) and `BREVO_SENDER_EMAIL` (defaults to `unipathnasc@gmail.com`; the sender or domain must be verified in Brevo or delivery will fail).

Never put these values in `lib/`, `firebase_options.dart`, or the repository. See `unipath-otp/README.md` for the service's security behavior.

## Deploying Firestore configuration

```bash
# Validate first
npx -y firebase-tools@latest deploy \
  --only firestore:rules,firestore:indexes \
  --project unipath-nasc --dry-run

# Deploy
npx -y firebase-tools@latest deploy \
  --only firestore:rules,firestore:indexes \
  --project unipath-nasc
```

## Project structure

- `lib/main.dart` - Firebase initialisation, Crashlytics, Analytics, App Check
- `lib/core/theme/` - brand colours and glass theme; keep `#5B21B6`, light mode, glassmorphism
- `lib/data/services/` - AuthService, Brevo OTP client, and other Firebase-backed services
- `lib/presentation/screens/auth/` - welcome, student login, registration, email OTP, admin login, splash routing
- `lib/presentation/screens/admin/` - admin dashboards and management screens
- `lib/presentation/screens/student/` - student home, quizzes, booking, appointments, feedback, chatbot
- `lib/presentation/widgets/` - reusable glass components and layout
- `unipath-otp/api/` - Vercel OTP send/verify functions
- `firestore.rules` / `firestore.indexes.json` - deployed Firestore security and index configuration

## Notes

- Firebase Auth is the only session authority; local cached profile values are never used as proof of identity or admin rights.
- Student profile document IDs are normalized mobile numbers such as `+91<10-digit>`.
- Email OTP login resolves the profile through the owner-only `student_emails/{lowercase-email}` mapping; new registrations create it, and legacy profiles heal it on first verified login.
- Firebase Authorized Domains are declared in `firebase.json`: `localhost`, `127.0.0.1`, `unipath-nasc.firebaseapp.com`, and `unipath-nasc.web.app`.
- Quiz results use lowercase email or normalized mobile document IDs.
- Student sign-in uses Brevo OTP plus Firebase custom tokens; Email Link is not used. Existing student Email/Password accounts can still sign in by OTP because the service finds the Auth user by email.
- `lib/data/services/email_otp_service.dart` is the live Brevo OTP HTTP client. `lib/presentation/screens/auth/email_login_screen.dart` is a compatibility route that renders `StudentLoginScreen`; it does not implement a separate sign-in flow.
- Cleanup of old appointments is client-side and runs when an admin opens the app; this is intentional on Spark.
- Crashlytics is native-only. `lib/main.dart` skips Crashlytics and App Check on web so Chrome starts cleanly.
- If a newly added Firebase plugin fails on web with `channel-error`, delete `.dart_tool/flutter_build/` and rebuild; a stale generated web plugin registrant is the usual cause.
- `GlassScaffold` is a `CupertinoPageScaffold` and provides no `Material` ancestor. `lib/main.dart` keeps a transparent `Material` above the Navigator in `MaterialApp.builder` so `TextField`, `TextFormField`, `DropdownButton` and other Material widgets work on every route. Do not remove it.
- Installable debug APK: `build/app/outputs/flutter-apk/app-debug.apk`.
- Release APK: `build/app/outputs/flutter-apk/app-release.apk` (built successfully after upgrading the Crashlytics Gradle plugin to `3.0.8`). Release builds currently use debug signing; a separate upload keystore is required before Play Store distribution. The Kotlin Gradle Plugin warning from Firebase and `share_plus` plugins is non-blocking for current builds.
