import 'package:flutter/material.dart';

import 'package:unipath/presentation/screens/auth/student_login_screen.dart';

/// Kept as a compatibility route name used by the welcome screen.
///
/// Student sign-in now uses a Brevo email OTP, so this screen simply renders
/// the canonical student login experience.
class EmailLoginScreen extends StatelessWidget {
  const EmailLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const StudentLoginScreen();
  }
}
