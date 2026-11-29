import 'package:firebase_auth/firebase_auth.dart';

/// Maps Firebase Auth failures to short, actionable messages.
///
/// Raw Firebase/Dart exception strings are kept out of the UI. The original
/// exception is still available to logs and Crashlytics through the call site.
String friendlyError(Object error) => friendlyAuthError(error);

String friendlyAuthError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'operation-not-allowed':
        return 'Email sign-in is temporarily unavailable. Please try again later.';
      case 'unauthorized-domain':
        return 'This browser domain is not authorised for sign-in. Open UniPath from the published website.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled. Contact the administrator.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a moment and try again.';
      case 'network-request-failed':
        return 'Network connection failed. Check your internet connection and try again.';
      case 'invalid-action-code':
      case 'expired-action-code':
        return 'This verification link is invalid or has expired. Request a new one.';
      case 'api-key-not-valid':
      case 'api-key-not-valid.-please-pass-a-valid-api-key':
        return 'The app configuration is invalid. Contact support.';
      case 'missing-continue-url':
      case 'invalid-continue-url':
        return 'The verification link is invalid. Try again.';
      case 'app-not-authorized':
      case 'app-not-installed':
        return 'This app is not authorised to use sign-in. Contact support.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'The email or password is incorrect.';
      case 'user-not-found':
        return 'No account was found for this email.';
      case 'invalid-custom-token':
      case 'custom-token-mismatch':
        return 'Your sign-in code is invalid. Request a new one.';
      case 'verification-failed':
        return 'We could not verify this email address. Request a new login code.';
      case 'web-context-cancelled':
        return 'Sign-in was cancelled. Try again.';
      default:
        final message = error.message?.trim();
        if (message != null && message.isNotEmpty) {
          return message;
        }
        return 'Sign-in failed. Please try again.';
    }
  }

  final text = error
      .toString()
      .replaceFirst(RegExp(r'^[A-Za-z]+\s*:\s*'), '')
      .trim();
  if (text.isEmpty || text == 'null') {
    return 'Something went wrong. Please try again.';
  }
  return text.length > 180 ? '${text.substring(0, 177)}...' : text;
}
