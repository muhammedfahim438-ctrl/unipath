# UniPath - Project Guide

## Project overview

UniPath is a Flutter mobile app for NASC College counselling and wellness. It supports student sign-in, learning-style and cognitive assessments, counsellor appointments, feedback, a rule-based support chatbot, and an admin dashboard.

## Fixed constraints

- Brand colour is `#5B21B6`; keep light mode and the existing glassmorphism design.
- Firebase project is `unipath-nasc`; project number `488930574454`.
- Firebase CLI is logged in as `muhammedfahim438@gmail.com`.
- Use Spark / free-tier Firebase features only. No Blaze plan, Gemini/Vertex AI, deployed Cloud Functions, Cloud Scheduler, or paid extensions.
- Firebase Auth is the only session authority. `SharedPreferences` is a cache, not an authorisation source.
- Admin access fails closed.
- Do not fabricate metrics, results, or configuration status.

## Stack

| Layer | Technology |
|---|---|
| Frontend | Flutter 3.12+, Dart 3.12+, MaterialApp |
| Auth | Brevo email OTP + Firebase custom token for students, Email/Password for admins, legacy Firebase Phone Auth |
| Database | Cloud Firestore with explicit rules and indexes |
| Observability | Firebase Crashlytics, Firebase Analytics |
| App integrity | Firebase App Check on Android/iOS |
| Messaging | Firebase Cloud Messaging |
| Local cache | `shared_preferences` |
| Chatbot | Local rule-based `ChatbotEngine`; no paid AI service |
| Exports | `pdf`, `printing`, `share_plus`, CSV workflows |

## Directory map

```text
lib/
├── main.dart                         # Firebase init, Crashlytics, Analytics, App Check
├── firebase_options.dart             # Generated Firebase config
├── core/theme/app_theme.dart         # Colours and light glass theme
├── data/services/
│   ├── auth_service.dart             # Custom-token sign-in, profiles, admin role check
│   ├── email_otp_service.dart        # Brevo OTP send/verify HTTP client
│   ├── chatbot_engine.dart           # Rule-based chatbot
│   ├── csv_export_service.dart       # CSV/report export
│   ├── housekeeping_service.dart     # Spark-compatible cleanup
│   └── quotes_service.dart           # Daily quotes
├── presentation/
│   ├── screens/auth/                 # Welcome, student login, registration, email OTP, admin login, splash routing
│   ├── screens/admin/                # Admin home, analytics, appointments, questions, feedback, CSV
│   ├── screens/student/              # Home, quizzes, booking, appointments, feedback, chatbot, profile
│   └── widgets/glass/                # Reusable glass components with accessibility semantics
└── design/                           # Design support assets/docs

firestore.rules                       # Deployed fail-closed Firestore rules
firestore.indexes.json                # Deployed composite indexes
firebase.json                         # Firestore rules/indexes, Hosting, Flutter config
SECURITY_ANALYSIS.md                  # Security review and residual risks
```

## Authentication flows

### Student registration with Brevo OTP

1. `RegistrationScreen` validates the form and stores a pending profile locally.
2. `EmailOTPService.sendOTP()` posts the email to `https://unipath-otp.vercel.app/api/send-otp`; Brevo sends a 6-digit code and the service stores only an HMAC hash in Firestore.
3. `EmailOtpScreen` collects the code. `EmailOTPService.verifyOTP()` posts it to `/api/verify-otp`; the service consumes the code, finds or creates the Firebase Auth user by email, sets `emailVerified: true`, and returns a Firebase custom token.
4. `AuthService.signInWithBrevoToken()` exchanges the token with `signInWithCustomToken()` and fails closed if Firebase does not report a verified email.
5. `AuthService.completePendingRegistration()` writes `students/{normalized-mobile}` and clears the pending profile. Firestore rules independently require the verified email claim.

### Student login with Brevo OTP

1. `StudentLoginScreen` asks only for the email address and sends a login code.
2. `EmailOtpScreen` verifies the code and signs in with the returned custom token.
3. The app routes to home or profile completion with `AuthService.getStudentProfileByEmail()`.
4. Existing Email/Password and old Email Link student accounts can sign in by OTP because the service locates the Auth user by email; no password reset is required.

### OTP service

`unipath-otp/api/send-otp.js` and `verify-otp.js` are Vercel functions, separate from Firebase Cloud Functions. The service account and Brevo key exist only in Vercel environment variables. OTP hashes and rate-limit document IDs use HMAC-SHA256; codes have a 10-minute expiry, 60-second resend cooldown, 5-send/10-minute IP limit, and 5-attempt verification lockout. See `unipath-otp/README.md`.

### Compatibility routes

`EmailLoginScreen` renders `StudentLoginScreen` so old welcome-screen imports keep working; it does not implement a separate sign-in flow. `lib/data/services/email_otp_service.dart` is the live Brevo OTP client.

### Legacy phone sign-in

`PhoneOtpScreen` still uses Firebase Phone Auth for existing accounts only. New registrations use Brevo OTP.

### Admin sign-in

`AdminLoginScreen` uses Firebase Email/Password. After password sign-in it calls `AuthService.isAdminUser()`, which requires:

- signed-in user with verified email
- `admin_users/{lowercase-email}` document exists
- `role == 'admin'`
- `active != false`

Failure signs the user out and shows an authorisation error. Splash routing performs the same check, so an email address alone never implies admin access.

## Firestore schema

Document IDs and fields below are the current working schema. Do not revert to older names such as `phone`, `bookedAt`, `slot`, `feedbackText`, `learningStyle`, or `completedAt`.

```text
students/{normalized-mobile}
  mobile, name, email, gender, dob, department, year,
  major12th, yearOfPassing, parentContact,
  createdAt, isProfileComplete

admin_users/{lowercase-email}
  email, role: 'admin', active: true

appointments/{auto-id}
  studentName, department, mobile, email, year,
  date, dateTimestamp, time, counsellor, session,
  status, createdAt

appointment_slots/{appointment-id}
  appointmentId, date, time, counsellor, status, createdAt
  PII-free availability projection used by booking screens

notifications/{appointment-id}
  appointmentId, type, title, message, studentName,
  date, time, counsellor, isRead, createdAt

feedback/{auto-id}
  rating, ratingLabel, feedback, isAnonymous,
  studentName, department, mobile, createdAt

thoughts/{auto-id}
  text, department, createdAt

learning_style_results/{lowercase-email-or-normalized-mobile}
  name, department, year, mobile, email,
  visual_score, auditory_score, kinesthetic_score,
  dominant_style, total_score, score_percent,
  date, createdAt

cognitive_results/{lowercase-email-or-normalized-mobile}
  mobile, name, email, department, year,
  totalScore, maxScore, domainScores, domainMax,
  answers, totalQuestions, createdAt, date

cognitive_questions/{auto-id}
  domain, order, text, options, scores, createdAt
  admin-managed; student-readable

quotes/{auto-id}
  admin-managed daily quotes
```

Normalization rules:

- Mobile: 10 digits become `+91<digits>`; 12 digits starting with `91` become `+91<digits>`.
- Email: trimmed and lowercased everywhere.
- Quiz-result document ID: lowercase verified email for email OTP users and admins, normalized verified phone for legacy phone users.

## Firestore rules summary

The deployed ruleset:

- requires verified Firebase Auth identity for writes;
- restricts admin role documents to admin writes and self-read of the caller's own role;
- restricts student profile reads/writes to the owner or admin;
- maintains an owner-only `student_emails/{lowercase-email}` mapping so OTP login can read a profile by document ID instead of a list query;
- ties appointment slot creation to its appointment in the same batch using `getAfter()`/`existsAfter()`;
- ties notifications to an appointment owned by the caller;
- enforces exact key sets, string type/length checks, numeric/map type checks, and server-created timestamps;
- makes quiz questions and quotes admin-managed;
- fails closed on missing role, denied reads, or malformed identity.

See `SECURITY_ANALYSIS.md` for the full audit, residual risks, and recommended production hardening.

## Firebase console setup still required

The code and rules are deployed, but these console steps remain user/account actions:

1. Keep Email/Password enabled for admins; students use Brevo OTP and do not enter a password. Do not enable Email Link.
2. Keep Phone Auth enabled only for legacy users.
3. Authorise `unipath-nasc.firebaseapp.com`, `localhost`, `127.0.0.1`, and every deployed hosting domain.
4. Deploy `unipath-otp` to Vercel with the Firebase service account, Brevo key, and `OTP_HASH_SECRET` environment variables.
5. Create the first admin Auth user and `admin_users/{lowercase-email}` role document.
6. Enable release App Check providers: Play Integrity for Android and App Attest/DeviceCheck for Apple.
7. Seed `cognitive_questions` from the admin screen or console.

## Development commands

```bash
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter run
```

Validate and deploy Firestore configuration:

```bash
npx -y firebase-tools@latest deploy \
  --only firestore:rules,firestore:indexes \
  --project unipath-nasc --dry-run

npx -y firebase-tools@latest deploy \
  --only firestore:rules,firestore:indexes \
  --project unipath-nasc
```

## Known limitations

- Appointment availability uses a client read before a batched write; simultaneous bookings of the same slot are still possible. Use a deterministic slot lock for production.
- App Check is activated client-side but not required by rules and not activated on web.
- Crashlytics has no Flutter web implementation; all Crashlytics calls in `main.dart` are guarded by `!kIsWeb` (otherwise web startup throws `pluginConstants['isCrashlyticsCollectionEnabled'] != null`).
- After adding a Firebase plugin, delete `.dart_tool/flutter_build/` before building web. A stale generated `web_plugin_registrant.dart` omits new plugins and causes web `channel-error` failures (for example, Analytics `logEvent`).
- `GlassScaffold` is built on `CupertinoPageScaffold`, so it has no `Material` ancestor. The transparent `Material` in `MaterialApp.builder` (`lib/main.dart`) is required by every `TextField`/`TextFormField`/`DropdownButton` route; removing it causes `No Material widget found` in debug builds.
- Cleanup is client-side and runs when an admin opens the app; Spark has no scheduled server cleanup.
- Legacy quiz-result documents with old IDs or schemas may need migration before they are visible under the strict rules.
- There is no committed Firestore emulator rule-test suite; use the Security Rules simulator before broad release.
- The AI-generated-code audit hardening excludes `dob`/`parentContact` from local caches and clears pending registration PII on logout, but Firestore rules still need cross-identity field constraints and rule-unit tests before broad release.
- No Firebase Cloud Functions are deployed. The unused `functions/` template folder was removed; `firebase.json` contains no functions config. The Brevo OTP service runs on Vercel.
- The live OTP service now reports version `2026-11-29-custom-token-hardened-v2` with all config booleans true, but real `POST /api/send-otp` and invalid `POST /api/verify-otp` both return 500. The likely cause is the service-account private key being stored with literal `\n` escapes or double-encoded JSON, so Firebase Admin cannot initialize even though the key fields exist. Version `2026-11-29-custom-token-hardened-v3` normalizes those forms and adds `firebaseAdminReady`/`firebaseProjectId` to `/api/health`. Redeploy from an authenticated Vercel session and recheck health plus send/verify.
- Release APK builds succeed with Crashlytics Gradle plugin `3.0.8`; the remaining Kotlin Gradle Plugin warning from Firebase and `share_plus` plugins is non-blocking for current builds. Release builds currently use debug signing.
