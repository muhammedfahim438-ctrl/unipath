import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'dart:async';

import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/admin/admin_home_screen.dart';
import 'package:unipath/presentation/screens/student/student_home_screen.dart';
import 'package:unipath/presentation/screens/student/student_profile_screen.dart';
import 'package:unipath/presentation/screens/auth/welcome_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
    _navTimer = Timer(const Duration(seconds: 3), _autoNavigate);
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _autoNavigate() async {
    if (!mounted) return;

    // Firebase Auth is the only authority for sessions. SharedPreferences
    // is used only to remember which mobile identifier a phone user had.
    final user = AuthService.currentUser;
    if (user != null) {
      final email = user.email?.toLowerCase();

      if (email != null && await AuthService.isAdminUser()) {
        if (!mounted) return;
        _navigateTo(const AdminHomeScreen());
        return;
      }

      if (email != null) {
        final profile = await AuthService.getStudentProfileByEmail(email);
        if (!mounted) return;
        // A local cache is not proof that Firestore still has a usable profile.
        // Route on the fresh lookup so stale cache cannot strand a student in
        // a dashboard with no identity data.
        _navigateTo(profile != null
            ? const StudentHomeScreen()
            : const StudentProfileScreen());
        return;
      }

      final mobile = user.phoneNumber ??
          await AuthService.getLoggedInMobile() ??
          '';
      if (mobile.isNotEmpty) {
        final exists = await AuthService.profileExists(mobile);
        if (!mounted) return;
        if (exists) {
          await AuthService.getStudentProfile(mobile);
          _navigateTo(const StudentHomeScreen());
          return;
        }
      }
    }

    if (!mounted) return;
    _navigateTo(const WelcomeScreen());
  }

  void _navigateTo(Widget screen) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => screen),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      backgroundColor: Colors.transparent,
      statusBarStyle: GlassStatusBarStyle.dark,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: ScaleTransition(
          scale: _scaleAnim,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 34),
              child: GlassPanel(
                radius: 34,
                padding: const EdgeInsets.fromLTRB(26, 34, 26, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Logo with a soft purple halo ──
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.primary.withValues(alpha: 0.18),
                                AppColors.primary.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.9),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    AppColors.primary.withValues(alpha: 0.28),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: Image.asset(
                              'assets/icon/app_icon.png',
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    const GlassPill(
                      label: 'NASC',
                      icon: CupertinoIcons.checkmark_seal_fill,
                      dense: true,
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'UniPath',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '"Your path to university and future success"',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.grey,
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 34),

                    const SizedBox(
                      width: 26,
                      height: 26,
                      child: CupertinoActivityIndicator(
                        color: AppColors.primary,
                        radius: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Preparing your path…',
                      style: TextStyle(
                        color: AppColors.grey.withValues(alpha: 0.85),
                        fontSize: 11.5,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
