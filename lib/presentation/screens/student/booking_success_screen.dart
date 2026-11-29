import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/student/student_home_screen.dart';

class BookingSuccessScreen extends StatelessWidget {
  final String date;
  final String time;
  final String counsellor;
  final String session;

  const BookingSuccessScreen({
    super.key,
    required this.date,
    required this.time,
    required this.counsellor,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      backgroundColor: Colors.transparent,
      statusBarStyle: GlassStatusBarStyle.dark,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
            child: GlassPanel(
              radius: 32,
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Success badge ──
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 132,
                        height: 132,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.green.withValues(alpha: 0.20),
                              AppColors.green.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.green.withValues(alpha: 0.22),
                              AppColors.green.withValues(alpha: 0.06),
                            ],
                          ),
                          border: Border.all(
                            color: AppColors.green.withValues(alpha: 0.3),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.green.withValues(alpha: 0.22),
                              blurRadius: 22,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          CupertinoIcons.checkmark_seal_fill,
                          color: AppColors.green,
                          size: 44,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Session Confirmed',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'We look forward to helping you.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.grey),
                  ),
                  const SizedBox(height: 26),

                  // ── Details ──
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      color: Colors.white.withValues(alpha: 0.45),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          CupertinoIcons.calendar,
                          'Date',
                          date,
                        ),
                        const SizedBox(height: 14),
                        _buildDetailRow(
                          CupertinoIcons.time,
                          'Time',
                          time,
                        ),
                        const SizedBox(height: 14),
                        _buildDetailRow(
                          CupertinoIcons.person_fill,
                          'Counsellor',
                          counsellor,
                        ),
                        const SizedBox(height: 14),
                        _buildDetailRow(
                          CupertinoIcons.sparkles,
                          'Session',
                          session,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  GlassPrimaryButton(
                    label: 'Back to Home',
                    icon: CupertinoIcons.house_fill,
                    onPressed: () => Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const StudentHomeScreen()),
                      (route) => false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        GlassIconBadge(icon: icon, size: 34, radius: 11, iconSize: 16),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
