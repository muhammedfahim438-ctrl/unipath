import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AnalyticsScreen> {
  bool _isLoading = true;
  String _errorMessage = '';

  int _totalStudents = 0;
  int _totalAppointments = 0;
  int _completedSessions = 0;
  int _pendingSessions = 0;
  int _cancelledSessions = 0;
  int _totalFeedback = 0;
  int _totalThoughts = 0;
  double _avgRating = 0.0;
  Map<String, int> _departmentWise = {};
  Map<String, int> _appointmentsByStatus = {};

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });
    }

    try {
      final results = await Future.wait([
        _db.collection('students').get(),
        _db.collection('appointments').get(),
        _db.collection('feedback').get(),
        _db.collection('thoughts').get(),
      ]);

      final studentsSnap = results[0];
      final appointmentsSnap = results[1];
      final feedbackSnap = results[2];
      final thoughtsSnap = results[3];

      // ── Appointment status counts ──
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

      // ── Average rating ──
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

      // ── Department breakdown ──
      final deptMap = <String, int>{};
      for (final doc in studentsSnap.docs) {
        final data = doc.data();
        final dept =
            (data['department'] ?? data['dept'] ?? 'Unknown').toString();
        deptMap[dept] = (deptMap[dept] ?? 0) + 1;
      }
      final sortedDepts = Map.fromEntries(
        deptMap.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)),
      );

      if (mounted) {
        setState(() {
          _totalStudents = studentsSnap.docs.length;
          _totalAppointments = appointmentsSnap.docs.length;
          _completedSessions = completed;
          _pendingSessions = pending;
          _cancelledSessions = cancelled;
          _totalFeedback = feedbackSnap.docs.length;
          _totalThoughts = thoughtsSnap.docs.length;
          _avgRating = avgRating;
          _departmentWise = sortedDepts;
          _appointmentsByStatus = {
            'Completed': completed,
            'Pending': pending,
            'Cancelled': cancelled,
          };
          _isLoading = false;
          _errorMessage = '';
        });
      }
    } catch (e) {
      debugPrint('AdminAnalytics ERROR: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  // ── Build ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      backgroundColor: Colors.transparent,
      statusBarStyle: GlassStatusBarStyle.dark,
      appBar: GlassAppBar(
        centerTitle: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: GlassRoundButton(
            icon: CupertinoIcons.arrow_left,
            size: 38,
            onTap: () => Navigator.pop(context),
          ),
        ),
        title: const Text(
          'Analytics',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GlassRoundButton(
              icon: CupertinoIcons.refresh,
              size: 38,
              onTap: _loadAnalytics,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 12),
                  Text('Loading analytics…',
                      style: TextStyle(color: AppColors.grey)),
                ],
              ),
            )
          : _errorMessage.isNotEmpty
              ? _buildErrorView()
              : RefreshIndicator(
                  onRefresh: _loadAnalytics,
                  color: AppColors.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 34),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Stats grid ──
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 11,
                          crossAxisSpacing: 11,
                          childAspectRatio: 1.5,
                          children: [
                            _StatCard(
                              title: 'Total Students',
                              value: '$_totalStudents',
                              icon: CupertinoIcons.person_2_fill,
                              color: AppColors.primary,
                            ),
                            _StatCard(
                              title: 'Appointments',
                              value: '$_totalAppointments',
                              icon: CupertinoIcons.calendar,
                              color: AppColors.blue,
                            ),
                            _StatCard(
                              title: 'Completed',
                              value: '$_completedSessions',
                              icon: CupertinoIcons.checkmark_circle_fill,
                              color: AppColors.green,
                            ),
                            _StatCard(
                              title: 'Pending',
                              value: '$_pendingSessions',
                              icon: CupertinoIcons.time,
                              color: AppColors.orange,
                            ),
                            _StatCard(
                              title: 'Feedback',
                              value: '$_totalFeedback',
                              icon: CupertinoIcons.text_bubble,
                              color: AppColors.primary,
                            ),
                            _StatCard(
                              title: 'Avg Rating',
                              value: _avgRating.toStringAsFixed(1),
                              icon: CupertinoIcons.star_fill,
                              color: const Color(0xFFF59E0B),
                              showStar: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 26),

                        // ── Appointment status ──
                        const GlassSectionTitle(
                          title: 'Appointment Status',
                          subtitle: 'Distribution of all bookings',
                        ),
                        const SizedBox(height: 12),
                        GlassPanel(
                          radius: 24,
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                          child: _totalAppointments == 0
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Center(
                                    child: Text(
                                      'No appointments yet',
                                      style: TextStyle(
                                          color: AppColors.grey, fontSize: 12.5),
                                    ),
                                  ),
                                )
                              : Column(
                                  children: _appointmentsByStatus.entries
                                      .map((e) => _buildProgressRow(
                                            e.key,
                                            e.value,
                                            _totalAppointments,
                                            _statusColor(e.key),
                                          ))
                                      .toList(),
                                ),
                        ),
                        const SizedBox(height: 24),

                        // ── Department breakdown ──
                        const GlassSectionTitle(
                          title: 'Students by Department',
                          subtitle: 'Top 10 departments',
                        ),
                        const SizedBox(height: 12),
                        GlassPanel(
                          radius: 24,
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                          child: _departmentWise.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Center(
                                    child: Text(
                                      'No data available',
                                      style: TextStyle(
                                          color: AppColors.grey, fontSize: 12.5),
                                    ),
                                  ),
                                )
                              : Column(
                                  children: _departmentWise.entries
                                      .take(10)
                                      .map((e) => _buildDeptRow(
                                            e.key,
                                            e.value,
                                            _totalStudents,
                                          ))
                                      .toList(),
                                ),
                        ),
                        const SizedBox(height: 24),

                        // ── Cancelled ──
                        const GlassSectionTitle(
                          title: 'Cancelled Sessions',
                          subtitle: 'Sessions students called off',
                        ),
                        const SizedBox(height: 12),
                        GlassPanel(
                          radius: 24,
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              GlassIconBadge(
                                icon: CupertinoIcons.xmark_circle_fill,
                                color: AppColors.red,
                                size: 48,
                                radius: 15,
                                iconSize: 23,
                              ),
                              const SizedBox(width: 13),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$_cancelledSessions',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.red,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const Text(
                                    'Total Cancelled',
                                    style: TextStyle(
                                        fontSize: 11.5, color: AppColors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── Engagement ──
                        const GlassSectionTitle(
                          title: 'Student Engagement',
                          subtitle: 'How often students reach out',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _EngagementCard(
                                title: 'Thoughts Shared',
                                value: '$_totalThoughts',
                                icon: CupertinoIcons.chat_bubble_2_fill,
                                color: AppColors.green,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: _EngagementCard(
                                title: 'Feedback Given',
                                value: '$_totalFeedback',
                                icon: CupertinoIcons.text_bubble,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
    );
  }

  // ── Error view ───────────────────────────────────────────────
  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassPanel(
          radius: 26,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const GlassIconBadge(
                icon: CupertinoIcons.exclamationmark_circle_fill,
                color: AppColors.red,
                size: 62,
                radius: 20,
                iconSize: 28,
              ),
              const SizedBox(height: 16),
              const Text(
                'Failed to load analytics',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                _errorMessage,
                style: const TextStyle(fontSize: 11.5, color: AppColors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              GlassPrimaryButton(
                label: 'Retry',
                icon: CupertinoIcons.refresh,
                height: 48,
                onPressed: _loadAnalytics,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────
  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return AppColors.green;
      case 'Pending':
        return AppColors.orange;
      case 'Cancelled':
        return AppColors.red;
      default:
        return AppColors.grey;
    }
  }

  Widget _buildProgressRow(String label, int value, int total, Color color) {
    final percent = total == 0 ? 0.0 : value / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$value',
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: percent,
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeptRow(String dept, int count, int total) {
    final percent = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dept,
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$count',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: percent,
              backgroundColor: AppColors.primary.withValues(alpha: 0.10),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stat Card ──────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final bool showStar;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.showStar = false,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 22,
      blur: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GlassIconBadge(
            icon: icon,
            color: color,
            size: 36,
            radius: 11,
            iconSize: 18,
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              showStar
                  ? Row(
                      children: [
                        Text(
                          value,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: color,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(CupertinoIcons.star_fill,
                            color: Color(0xFFF59E0B), size: 15),
                      ],
                    )
                  : Text(
                      value,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: color,
                        letterSpacing: -0.5,
                      ),
                    ),
              Text(
                title,
                style: const TextStyle(fontSize: 10.5, color: AppColors.grey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Engagement Card ────────────────────────────────────────────
class _EngagementCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _EngagementCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 22,
      blur: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassIconBadge(
            icon: icon,
            color: color,
            size: 40,
            radius: 13,
            iconSize: 20,
          ),
          const SizedBox(height: 11),
          Text(
            value,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 11, color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}
