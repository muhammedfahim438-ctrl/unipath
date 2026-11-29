import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/auth/welcome_screen.dart';
import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/data/services/housekeeping_service.dart';
import 'package:unipath/presentation/screens/admin/counsellor_picker_screen.dart';
import 'package:unipath/presentation/screens/admin/assessment_screen.dart';
import 'package:unipath/presentation/screens/admin/feedback_inbox_screen.dart';
import 'package:unipath/presentation/screens/admin/analytics_screen.dart';
import 'package:unipath/presentation/screens/admin/csv_import_screen.dart';
import 'package:unipath/presentation/screens/admin/student_directory_screen.dart';
import 'package:unipath/presentation/screens/admin/cognitive_manager_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminHomeScreen> {
  // ✅ All stats that match the Analytics screen
  int _totalStudents = 0;
  int _totalAppointments = 0;
  int _completedSessions = 0;
  int _pendingSessions = 0;
  int _cancelledSessions = 0;
  int _totalFeedback = 0;
  double _avgRating = 0.0;

  bool _isLoading = true;
  String? _statsError;

  @override
  void initState() {
    super.initState();
    _loadStats();
    // Fire-and-forget: cleans up old completed/cancelled
    // appointments (7+ days past their session date) in the
    // background. Doesn't block the dashboard from loading.
    HousekeepingService.runCleanup();
  }

  Future<void> _loadStats() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _statsError = null;
      });
    }

    try {
      // ✅ Run all queries in parallel — same as Analytics screen
      final results = await Future.wait([
        FirebaseFirestore.instance.collection('students').get(),
        FirebaseFirestore.instance.collection('appointments').get(),
        FirebaseFirestore.instance.collection('feedback').get(),
      ]);

      final studentsSnap     = results[0];
      final appointmentsSnap = results[1];
      final feedbackSnap     = results[2];

      // ✅ Count appointment statuses (case-insensitive, same as Analytics)
      int completed = 0, pending = 0, cancelled = 0;
      for (final doc in appointmentsSnap.docs) {
        final status =
            (doc.data()['status'] ?? '').toString().toLowerCase().trim();
        if (status == 'completed') {
          completed++;
        } else if (status == 'pending') {
          pending++;
        } else if (status == 'cancelled') {
          cancelled++;
        }
      }

      // ✅ Average rating — same logic as Analytics screen
      double totalRating = 0;
      int ratingCount = 0;
      for (final doc in feedbackSnap.docs) {
        final data = doc.data();
        if (data.containsKey('rating') && data['rating'] != null) {
          totalRating += (data['rating'] as num).toDouble();
          ratingCount++;
        }
      }
      final avgRating = ratingCount == 0 ? 0.0 : totalRating / ratingCount;

      if (mounted) {
        setState(() {
          _totalStudents      = studentsSnap.docs.length;
          _totalAppointments  = appointmentsSnap.docs.length;
          _completedSessions  = completed;
          _pendingSessions    = pending;
          _cancelledSessions  = cancelled;
          _totalFeedback      = feedbackSnap.docs.length;
          _avgRating          = avgRating;
          _isLoading          = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statsError =
              'Dashboard numbers could not be loaded. Check your connection and try again.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  Widget _buildStatsError() {
    return GlassPanel(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassIconBadge(
            icon: CupertinoIcons.wifi_exclamationmark,
            size: 46,
            radius: 14,
            iconSize: 22,
          ),
          const SizedBox(height: 14),
          const Text(
            'Numbers unavailable',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _statsError ?? 'Dashboard numbers could not be loaded.',
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          GlassPrimaryButton(
            label: 'Retry',
            icon: CupertinoIcons.refresh,
            onPressed: _loadStats,
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveGrid({
    required double childAspectRatio,
    required List<Widget> children,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 700
                ? 3
                : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: childAspectRatio,
          children: children,
        );
      },
    );
  }

  // ── Screens for each nav tab ──
  Widget _buildBody() {
    // Home dashboard content
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Welcome Row ──
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: const Icon(CupertinoIcons.person,
                            color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Hello, Admin',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark)),
                            Text(
                              AuthService.currentUser?.email ??
                                  'Administrator',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Stats Grid — now shows real values like Analytics ──
                  _statsError != null
                      ? _buildStatsError()
                      : _buildResponsiveGrid(
                          childAspectRatio: 1.4,
                          children: [
                      _buildStatCard(
                        'Total Students',
                        '$_totalStudents',
                        CupertinoIcons.person_2_fill,
                        AppColors.primary,
                        AppColors.primaryLight,
                      ),
                      _buildStatCard(
                        'Total Appointments',
                        '$_totalAppointments',
                        CupertinoIcons.calendar,
                        AppColors.blue,
                        const Color(0xFFDBEAFE),
                      ),
                      _buildStatCard(
                        'Completed Sessions',
                        '$_completedSessions',
                        CupertinoIcons.checkmark_circle_fill,
                        AppColors.green,
                        const Color(0xFFDCFCE7),
                      ),
                      _buildStatCard(
                        'Pending Sessions',
                        '$_pendingSessions',
                        CupertinoIcons.time,
                        AppColors.orange,
                        const Color(0xFFFFEDD5),
                      ),
                      _buildStatCard(
                        'Cancelled Sessions',
                        '$_cancelledSessions',
                        CupertinoIcons.xmark_circle_fill,
                        AppColors.red,
                        const Color(0xFFFEE2E2),
                      ),
                      // ✅ NEW: Total Feedback card
                      _buildStatCard(
                        'Total Feedback',
                        '$_totalFeedback',
                        CupertinoIcons.chat_bubble_2_fill,
                        AppColors.primary,
                        AppColors.primaryLight,
                      ),
                      // ✅ NEW: Avg Rating card
                      _buildStatCard(
                        'Avg Rating',
                        '${_avgRating.toStringAsFixed(1)} ★',
                        CupertinoIcons.star_fill,
                        const Color(0xFFF59E0B),
                        const Color(0xFFFEF3C7),
                      ),
                          ],
                      ),
                  const SizedBox(height: 24),

                  // ── Quick Actions ──
                  const Text('Quick Actions',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark)),
                  const SizedBox(height: 16),

                  _buildResponsiveGrid(
                    childAspectRatio: 1.3,
                    children: [
                      _buildActionCard(
                        'Assessment',
                        CupertinoIcons.doc_text_fill,
                        AppColors.primary,
                        AppColors.primaryLight,
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const AssessmentScreen()),
                        ),
                      ),
                      _buildActionCard(
                        'Appointments',
                        CupertinoIcons.calendar,
                        AppColors.blue,
                        const Color(0xFFDBEAFE),
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const CounsellorPickerScreen()),
                        ),
                      ),
                      _buildActionCard(
                        'Analytics',
                        CupertinoIcons.chart_bar_fill,
                        AppColors.green,
                        const Color(0xFFDCFCE7),
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const AnalyticsScreen()),
                        ),
                      ),
                      _buildActionCard(
                        'Feedback',
                        CupertinoIcons.chat_bubble_2_fill,
                        AppColors.orange,
                        const Color(0xFFFFEDD5),
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const FeedbackInboxScreen()),
                        ),
                      ),
                      _buildActionCard(
  'Students',
  CupertinoIcons.person_2_fill,
  AppColors.primary,
  AppColors.primaryLight,
  () => Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => const StudentDirectoryScreen()),
  ),
),
                      _buildActionCard(
  'Cognitive Test',
  CupertinoIcons.lightbulb_fill,
  Color(0xFF7C3AED),
  Color(0xFFEDE9FE),
  () => Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => const CognitiveManagerScreen()),
  ),
),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Logout Button ──
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(CupertinoIcons.arrow_right_square,
                          color: AppColors.primary),
                      label: const Text('Logout',
                          style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 16)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            );
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      backgroundColor: Colors.transparent,
      statusBarStyle: GlassStatusBarStyle.dark,
      appBar: GlassAppBar(
        centerTitle: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: const LinearGradient(
                colors: [Color(0xFF3B0764), AppColors.primary],
              ),
            ),
            child: const Icon(
              CupertinoIcons.lock_shield_fill,
              size: 15,
              color: Colors.white,
            ),
          ),
        ),
        title: const Text(
          'Admin',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          GlassRoundButton(
            icon: CupertinoIcons.refresh,
            size: 38,
            onTap: _loadStats,
          ),
          const SizedBox(width: 8),
          GlassRoundButton(
            icon: CupertinoIcons.doc_text,
            size: 38,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CsvImportScreen()),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    Color lightColor,
  ) {
    return GlassPanel(
      radius: 20,
      blur: 18,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GlassIconBadge(
            icon: icon,
            color: color,
            size: 40,
            radius: 12,
            iconSize: 21,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: color,
                      letterSpacing: -0.5)),
              Text(title,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.grey)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(
    String title,
    IconData icon,
    Color color,
    Color lightColor,
    VoidCallback onTap,
  ) {
    return GlassPanel(
      radius: 20,
      blur: 18,
      padding: const EdgeInsets.all(15),
      onTap: onTap,
      semanticLabel: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GlassIconBadge(
            icon: icon,
            color: color,
            size: 44,
            radius: 13,
            iconSize: 23,
          ),
          Text(title,
              style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark)),
        ],
      ),
    );
  }
}
