import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Cache profile locally ───────────────────────────────────────────
  static Future<void> _cacheProfile(
      Map<String, dynamic> data) async {
    // SharedPreferences is an unencrypted convenience cache. Do not persist
    // the most sensitive profile fields here; the profile screen reads them
    // fresh from Firestore instead.
    final cached = Map<String, dynamic>.from(data)
      ..remove('dob')
      ..remove('parentContact');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile', jsonEncode(cached));
  }

  // ── Get cached profile ──────────────────────────────────────────────
  static Future<Map<String, dynamic>?> getCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('profile');
    if (data != null) {
      try {
        final decoded =
            jsonDecode(data) as Map<String, dynamic>;
        const oldDepts = [
          'Computer Science', 'IOT', 'Biology',
          'Physics', 'Mathematics', 'Chemistry',
          'Commerce', 'Arts'
        ];
        if (oldDepts.contains(decoded['department'])) {
          await prefs.remove('profile');
          return null;
        }
        return decoded;
      } catch (_) {
        await prefs.remove('profile');
        return null;
      }
    }
    return null;
  }

  // ── Clear cache ─────────────────────────────────────────────────────
  static Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('profile');
  }

  static String normalizeMobile(String mobile) {
    final digits = mobile.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '+91$digits';
    if (digits.length == 12 && digits.startsWith('91')) {
      return '+$digits';
    }
    return mobile.trim();
  }

  // ── Check if mobile already registered ──────────────────────────────
  // Rules deny unauthenticated reads. This is only used as a best-effort
  // hint; registerStudent() fails closed if the document already exists.
  static Future<bool> isMobileRegistered(String mobile) async {
    try {
      final doc = await _firestore
          .collection('students')
          .doc(normalizeMobile(mobile))
          .get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  // ── Registration draft (survives the Brevo OTP round-trip) ──────────
  static Future<void> savePendingProfile(
      Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pendingProfile', jsonEncode(profile));
  }

  static Future<Map<String, dynamic>?> getPendingProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('pendingProfile');
    if (raw == null) return null;
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      await clearPendingProfile();
      return null;
    }
  }

  static Future<void> clearPendingProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pendingProfile');
  }

  // ── Register student (only after the email address is verified) ─────
  static Future<void> registerStudent({
    required String mobile,
    required String name,
    required String email,
    required String gender,
    required String dob,
    required String department,
    required String year,
    required String major12th,
    required String yearOfPassing,
    required String parentContact,
  }) async {
    final user = _auth.currentUser;
    if (user == null ||
        user.email == null ||
        !user.emailVerified ||
        user.email!.toLowerCase() != email.trim().toLowerCase()) {
      throw Exception(
          'Verify your email address before completing registration.');
    }

    final normalizedEmail = email.trim().toLowerCase();
    final normalizedMobile = normalizeMobile(mobile);

    final data = {
      'mobile': normalizedMobile,
      'name': name,
      'email': normalizedEmail,
      'gender': gender,
      'dob': dob,
      'department': department,
      'year': year,
      'major12th': major12th,
      'yearOfPassing': yearOfPassing,
      'parentContact': parentContact,
      'createdAt': FieldValue.serverTimestamp(),
      'isProfileComplete': true,
    };

    try {
      final batch = _firestore.batch();
      batch.set(_firestore.collection('students').doc(normalizedMobile), data);
      // OTP login starts with an email, so keep a small owner-only mapping to
      // the normalized mobile document ID. This is a direct document read and
      // avoids a list query that Firestore rules cannot authorize per result.
      batch.set(_firestore.collection('student_emails').doc(normalizedEmail), {
        'email': normalizedEmail,
        'mobile': normalizedMobile,
      });
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw Exception(
            'This mobile number is already registered!');
      }
      rethrow;
    }

    await _cacheProfile(data);
    await saveLoggedInEmail(normalizedEmail);
    await saveLoggedInMobile(normalizedMobile);
  }

  static Future<bool> completePendingRegistration() async {
    final profile = await getPendingProfile();
    if (profile == null) return false;

    await registerStudent(
      mobile: profile['mobile'] as String? ?? '',
      name: profile['name'] as String? ?? '',
      email: profile['email'] as String? ?? '',
      gender: profile['gender'] as String? ?? '',
      dob: profile['dob'] as String? ?? '',
      department: profile['department'] as String? ?? '',
      year: profile['year'] as String? ?? '',
      major12th: profile['major12th'] as String? ?? '',
      yearOfPassing: profile['yearOfPassing'] as String? ?? '',
      parentContact: profile['parentContact'] as String? ?? '',
    );
    await clearPendingProfile();
    return true;
  }

  // ── Send phone OTP (Firebase Auth) ──────────────────────────────────
  static Future<void> sendOTP({
    required String mobile,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: normalizeMobile(mobile),
      verificationCompleted:
          (PhoneAuthCredential credential) {},
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Verification failed');
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (String verificationId) {},
    );
  }

  // ── Verify phone OTP ────────────────────────────────────────────────
  static Future<User?> verifyOTP({
    required String verificationId,
    required String otp,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: otp,
    );
    final result =
        await _auth.signInWithCredential(credential);
    return result.user;
  }

  // ── Get student profile ─────────────────────────────────────────────
  static Future<Map<String, dynamic>?> getStudentProfile(
      String mobile) async {
    try {
      final doc = await _firestore
          .collection('students')
          .doc(normalizeMobile(mobile))
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        await _cacheProfile(data);
        return data;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  // ── Update student profile ──────────────────────────────────────────
  static Future<void> updateStudentProfile({
    required String mobile,
    required Map<String, dynamic> data,
  }) async {
    final normalizedMobile = normalizeMobile(mobile);
    // Identity fields are immutable and enforced by Firestore rules.
    final editable = Map<String, dynamic>.from(data)
      ..remove('mobile')
      ..remove('email')
      ..remove('createdAt');

    await _firestore
        .collection('students')
        .doc(normalizedMobile)
        .update(editable);

    final cached = await getCachedProfile();
    if (cached != null) {
      cached.addAll(editable);
      await _cacheProfile(cached);
    }
  }

  // ── Check if profile exists ─────────────────────────────────────────
  static Future<bool> profileExists(String mobile) async {
    try {
      final doc = await _firestore
          .collection('students')
          .doc(normalizeMobile(mobile))
          .get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  // ── Logout ──────────────────────────────────────────────────────────
  static Future<void> logout() async {
    await clearCache();
    await clearLoggedInEmail();
    await clearPendingProfile();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('loggedInMobile');
    await prefs.remove('admin_email');
    await prefs.remove('email_otp_email');
    await _auth.signOut();
  }

  static User? get currentUser => _auth.currentUser;

  // ── Check if email is registered ────────────────────────────────────
  static Future<bool> isEmailRegistered(String email) async {
    try {
      final user = _auth.currentUser;
      if (user?.email != null &&
          user!.email!.toLowerCase() == email.toLowerCase()) {
        return true;
      }
      final query = await _firestore
          .collection('students')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      return query.docs.isNotEmpty;
    } catch (_) {
      // Fail closed: do not claim the email is unregistered when access
      // is denied. Registration still handles duplicate accounts itself.
      return true;
    }
  }

  // ── Brevo OTP session (custom token issued by the OTP service) ──────
  static Future<UserCredential> signInWithBrevoToken(String token) async {
    final credential = await _auth.signInWithCustomToken(token);
    await credential.user?.reload();

    // Fail closed: the OTP service is the only authority that can mark the
    // email verified, and Firestore rules independently require that claim.
    if (!(_auth.currentUser?.emailVerified ?? false)) {
      await _auth.signOut();
      throw Exception(
          'Email verification could not be confirmed. Request a new code.');
    }

    final email = credential.user?.email?.toLowerCase();
    if (email != null && email.isNotEmpty) {
      await saveLoggedInEmail(email);
    }
    return credential;
  }

  // ── Admin role check (fails closed) ─────────────────────────────────
  static Future<bool> isAdminUser() async {
    final user = _auth.currentUser;
    final email = user?.email?.toLowerCase();
    if (user == null || email == null || !user.emailVerified) {
      return false;
    }
    try {
      final doc = await _firestore
          .collection('admin_users')
          .doc(email)
          .get();
      final data = doc.data();
      return doc.exists &&
          data?['role'] == 'admin' &&
          data?['active'] != false;
    } catch (_) {
      return false;
    }
  }

  // ── Check if profile exists by email ────────────────────────────────
  static Future<bool> profileExistsByEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    if (_auth.currentUser?.email?.toLowerCase() != normalized) {
      return false;
    }
    try {
      final query = await _firestore
          .collection('students')
          .where('email', isEqualTo: normalized)
          .limit(1)
          .get();
      return query.docs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // ── Resolve the mobile document ID from a verified email ───────────
  static Future<String?> getMobileForEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    if (_auth.currentUser?.email?.toLowerCase() != normalized) {
      return null;
    }
    try {
      final doc =
          await _firestore.collection('student_emails').doc(normalized).get();
      if (!doc.exists) return null;
      return doc.get('mobile') as String?;
    } catch (_) {
      return null;
    }
  }

  // ── Get student profile by email ────────────────────────────────────
  static Future<Map<String, dynamic>?> getStudentProfileByEmail(
      String email) async {
    final normalized = email.trim().toLowerCase();
    if (_auth.currentUser?.email?.toLowerCase() != normalized) {
      return null;
    }

    // Preferred path: direct document read via the owner-only email mapping.
    final mappedMobile = await getMobileForEmail(normalized);
    if (mappedMobile != null && mappedMobile.isNotEmpty) {
      final profile = await getStudentProfile(mappedMobile);
      if (profile != null) {
        await saveLoggedInEmail(normalized);
        await saveLoggedInMobile(mappedMobile);
        return profile;
      }
    }

    // Legacy fallback for profiles created before the mapping existed. Rules
    // may deny this query; fail closed and let the caller show profile setup.
    try {
      final query = await _firestore
          .collection('students')
          .where('email', isEqualTo: normalized)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final data = query.docs.first.data();
        // Heal the mapping for future logins.
        final mobile = data['mobile'] as String?;
        if (mobile != null && mobile.isNotEmpty) {
          try {
            await _firestore.collection('student_emails').doc(normalized).set({
              'email': normalized,
              'mobile': mobile,
            });
          } catch (_) {
            // Keep the legacy fallback usable even if mapping creation is denied.
          }
          await saveLoggedInMobile(mobile);
        }
        await _cacheProfile(data);
        await saveLoggedInEmail(normalized);
        return data;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  // ── Session helpers ─────────────────────────────────────────────────
  static Future<void> saveLoggedInMobile(String mobile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('loggedInMobile', normalizeMobile(mobile));
  }

  static Future<String?> getLoggedInMobile() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('loggedInMobile');
  }

  static Future<void> saveLoggedInEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('loggedInEmail', email.toLowerCase());
  }

  static Future<String?> getLoggedInEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('loggedInEmail');
  }

  static Future<void> clearLoggedInEmail() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('loggedInEmail');
  }
}
