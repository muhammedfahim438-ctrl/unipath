import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class EmailOTPService {
  static const String _baseUrl = 'https://unipath-otp.vercel.app';

  static Future<void> sendOTP(String toEmail) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/api/send-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': toEmail}),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to send OTP: ${response.body}');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('email_otp_email', toEmail);
  }

  static Future<bool> verifyOTP(String email, String enteredOTP) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/api/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'otp': enteredOTP}),
      );

      if (response.statusCode != 200) return false;

      final data = jsonDecode(response.body);
      return data['valid'] == true;
    } catch (e) {
      return false;
    }
  }
}