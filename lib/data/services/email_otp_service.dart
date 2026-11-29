import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class OtpVerificationResult {
  final bool valid;
  final String? token;
  final bool isNewUser;

  const OtpVerificationResult({
    required this.valid,
    this.token,
    this.isNewUser = false,
  });
}

class EmailOTPService {
  static const String _baseUrl = 'https://unipath-otp.vercel.app';

  static Future<void> sendOTP(String toEmail) async {
    final email = toEmail.trim().toLowerCase();
    final response = await _postJson(
      '/api/send-otp',
      {'email': email},
      'Unable to send the code.',
    );

    if (response.statusCode != 200) {
      throw Exception(_errorFromResponse(response, 'Unable to send the code.'));
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('email_otp_email', email);
  }

  static Future<OtpVerificationResult> verifyOTP(
    String email,
    String enteredOTP,
  ) async {
    final response = await _postJson(
      '/api/verify-otp',
      {
        'email': email.trim().toLowerCase(),
        'otp': enteredOTP.trim(),
      },
      'Unable to verify the code.',
    );

    if (response.statusCode != 200) {
      throw Exception(
          _errorFromResponse(response, 'Unable to verify the code.'));
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Unexpected verification response. Try again.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected verification response. Try again.');
    }

    final valid = decoded['valid'] == true;
    if (!valid) {
      return const OtpVerificationResult(valid: false);
    }

    final token = decoded['token'] as String?;
    if (token == null || token.isEmpty) {
      throw Exception('Verification succeeded but no session was returned.');
    }

    return OtpVerificationResult(
      valid: true,
      token: token,
      isNewUser: decoded['isNewUser'] == true,
    );
  }

  static Future<http.Response> _postJson(
    String path,
    Map<String, dynamic> body,
    String fallback,
  ) async {
    try {
      return await http.post(
        Uri.parse('$_baseUrl$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
    } on http.ClientException catch (_) {
      throw Exception(
          'Network connection failed. Check your internet connection and try again.');
    } catch (_) {
      throw Exception('$fallback Try again.');
    }
  }

  static String _errorFromResponse(http.Response response, String fallback) {
    try {
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['error'];
        if (message is String && message.isNotEmpty) return message;
      }
    } catch (_) {
      // Keep the generic fallback: provider bodies can contain internal detail.
    }
    if (response.statusCode == 429) {
      return 'Too many attempts. Wait a moment and try again.';
    }
    if (response.statusCode >= 500) {
      return 'The OTP service is unavailable. Try again shortly.';
    }
    return fallback;
  }
}
