# UniPath Security Analysis

Last reviewed: 2026-11-29  
Firebase project: `unipath-nasc`  
Firestore database: `(default)`  
Plan constraint: Spark / free tier only. No Blaze, Gemini/Vertex, Cloud Functions deployment, Cloud Scheduler, or paid Firebase features are used.

## Status

- `firestore.rules` passed a fresh Firebase CLI dry-run compiler check after the Brevo OTP identity-comment update; the ruleset was previously released to Cloud Firestore.
- `firestore.indexes.json` was deployed successfully to the default database.
- `flutter analyze --no-fatal-infos --no-fatal-warnings` reports `No issues found!`.
- `flutter test` passed and `flutter build web --release` succeeded after the Brevo OTP client integration.
- `node --check` passed for `otp-utils.js`, `send-otp.js`, and `verify-otp.js`.
- Firebase Auth is the only session authority. `SharedPreferences` values are convenience caches only.
- Student sign-in uses the Vercel Brevo OTP service. Verification mints a Firebase custom token with `email` and `email_verified` developer claims; the app rejects the session if Firebase does not report a verified email.
- Admin access fails closed: a valid password alone is not enough. The signed-in user must have a verified email and an active `admin_users/{lowercase-email}` document with `role: 'admin'`.
- OTP secrets and the Firebase service-account key exist only in Vercel environment variables. The Flutter app stores only the service URL.

## What the deployed rules enforce

| Area | Enforcement |
|---|---|
| Identity | Reads/writes use Firebase Auth tokens. Students get verified email claims from Brevo OTP custom tokens, admins use verified Email/Password, and legacy phone users must have a Firebase phone claim. |
| Student profiles | Students can read only their own profile; updates use an editable-field allowlist and cannot change `mobile`, `email`, or `createdAt`. Admin can manage all profiles. |
| Appointments | Students can read only appointments matching their verified email or phone. Students can create only their own pending appointment and can only cancel it; admin controls completion and deletion. |
| Appointment slots | Slot documents contain no student PII. A student can create a slot only in the same batch as the matching appointment; `getAfter()`/`existsAfter()` tie `appointmentId`, `date`, `time`, and `counsellor` together. |
| Notifications | The notification document ID must equal its appointment ID, and the appointment must belong to the signed-in student. Admin-only read/update/delete. |
| Feedback | Anonymous feedback must have `studentName: 'Anonymous'` and an empty mobile. Identified phone users must match their phone claim; identified email users use an empty mobile. Admin-only reads and moderation. |
| Thoughts | Signed-in users can create short thoughts; updates are denied; admin can delete. |
| Quotes and cognitive questions | Student-readable, admin-managed only. Students can no longer seed questions. |
| Quiz results | Document ID must be the lowercase verified email or normalized verified phone. Create and update both enforce exact key sets, type checks, size limits, and immutable `createdAt`. |
| Admin roles | `admin_users/{email}` is console/bootstrap managed. Clients and rules both fail closed if the role document, `role`, `active`, or email verification is missing. |

## Red-team audit results

The rules were reviewed against the mandatory bypass checklist:

1. **Update bypass:** Closed for student profiles (immutable identity fields and editable allowlist), appointments (only `status == 'cancelled'` by the owner), thoughts (`update: false`), and quiz results (create/update both validate types and identity).
2. **Authority source:** Admin authority comes from `admin_users/{email}`, never from `request.resource.data`. Identity comes from Firebase Auth claims, not cached local values.
3. **Business logic:** Slot creation is atomically tied to the appointment in the same batch. Notifications are tied to the appointment by document ID and ownership check.
4. **Privilege escalation:** Students cannot write `admin_users`, cannot change their own student ID/email, and cannot promote themselves.
5. **Type confusion and oversized payloads:** User-controlled strings have explicit type and maximum-length checks. Quiz scores and result maps are type-checked. `createdAt == request.time` on create prevents client-supplied timestamps.
6. **Cross-tenant access:** Ownership is derived from the auth token and either the document ID or document fields. Admin-only collections are not readable by students.

## Residual risks and required follow-up

1. **Console and OTP-service configuration are still required.** Keep Email/Password enabled for admins, keep Phone enabled only for legacy users, and configure the authorised domains in the Firebase console. Deploy `unipath-otp` with `FIREBASE_SERVICE_ACCOUNT_KEY`, `BREVO_API_KEY`, and `OTP_HASH_SECRET`; student OTP sign-in cannot work without it. See `README.md`.
2. **Admin bootstrap is manual and intentional.** Create the first admin in Firebase Console: an Email/Password Auth user with a verified email, plus `admin_users/<lowercase-email>` containing `email`, `role: 'admin'`, and `active: true`. Until then, admin access is denied.
3. **Simultaneous double-booking is still possible.** Two students can read the same free slot before either writes. Rules prevent orphaned or fabricated slots but do not enforce uniqueness across separate random slot document IDs. For production, move to a deterministic slot-reservation document ID or a transaction/lock keyed by date + time + counsellor.
4. **App Check is defence in depth only.** It is activated for Android/iOS in release and debug providers in debug mode, but it is not activated on web and the rules do not require an App Check assertion. Release providers must be enabled in the Firebase console.
5. **Legacy accounts remain supported.** Rules treat a verified Firebase phone number as an identity for backward compatibility. Old Email Link and Email/Password student accounts can sign in with a Brevo OTP because the service finds or creates the Firebase user by email; no password reset is required. Phone sign-in inherits SMS/SIM-swap risk; migrate active users to email OTP and disable Phone Auth once legacy accounts are gone.
6. **Cleanup is client-side on Spark.** `HousekeepingService` runs when an admin opens the app. Cloud Scheduler/Cloud Functions are intentionally not used because they require Blaze.
7. **No live rule-unit test suite was executed.** Validation performed here was CLI compilation plus code review and analyzer checks. Use the Firestore emulator or Security Rules simulator with representative user/admin/attacker cases before broad release.
8. **Legacy data may need migration.** Very old quiz-result document IDs or schemas may not satisfy the current identity-based rules. Migrate those documents to lowercase-email or normalized-mobile IDs before expecting them to appear.
9. **Public Firebase config is expected.** `firebase_options.dart` contains public client configuration, not secrets. Firestore rules are the security boundary. No private keys or service-account credentials are stored in the repository. The OTP service account is highly privileged and must stay in Vercel environment variables only.
10. **OTP service is deployed but runtime verification still fails.** Live `GET /api/health` now returns version `2026-11-29-custom-token-hardened-v2`, `no-store`, an origin allowlist, and all config booleans true. However, correctly encoded live requests to both `POST /api/send-otp` and `POST /api/verify-otp` return 500 generic errors. The failure is shared by both endpoints, so it is before Brevo/Firestore business logic; the most likely cause is that `FIREBASE_SERVICE_ACCOUNT_KEY` exists but Firebase Admin cannot initialize it, for example literal `\n` escapes in `private_key` or double-encoded JSON. Version `2026-11-29-custom-token-hardened-v3` normalizes those encodings and adds `firebaseAdminReady` plus `firebaseProjectId` to health output. The Vercel CLI is logged out here and no `VERCEL_TOKEN` is set, so v3 could not be redeployed from this session. Do not treat Brevo → Firebase custom-token sign-in as working until health shows `firebaseAdminReady: true`, `firebaseProjectId: unipath-nasc`, and a real send/verify succeeds.
11. **AI-generated-code audit follow-up.** Local caches now exclude `dob` and `parentContact`, and logout clears pending registration PII. Neither hardcoded private secrets nor a prompt-injection sink was found. Firestore rules still permit cross-identity field claims (an arbitrary `email` on a phone-authenticated appointment, or an arbitrary `mobile` on an email-authenticated profile); constrain those fields and add rule-unit tests before broad production release.

## Verification commands

```bash
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter build web --release
flutter build apk --release

node --check unipath-otp/api/otp-utils.js
node --check unipath-otp/api/send-otp.js
node --check unipath-otp/api/verify-otp.js
node --check unipath-otp/api/health.js

npx -y firebase-tools@latest deploy \
  --only firestore:rules,firestore:indexes \
  --project unipath-nasc --dry-run

npx -y firebase-tools@latest deploy \
  --only firestore:rules,firestore:indexes \
  --project unipath-nasc
```
