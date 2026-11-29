import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/data/services/auth_service.dart';

class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key});

  @override
  State<MyAppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<MyAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> _upcomingAppointments = [];
  List<Map<String, dynamic>> _pastAppointments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadAppointments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ─── Load appointments from Firebase ──────────────────────
  Future<void> _loadAppointments() async {
    try {
      // Query only with the identity Firebase Auth actually verified.
      final user = AuthService.currentUser;
      final allDocs = <String, Map<String, dynamic>>{};

      final email = user?.email?.toLowerCase();
      final mobile = user?.phoneNumber != null
          ? AuthService.normalizeMobile(user!.phoneNumber!)
          : null;

      if (email != null) {
        final snap = await FirebaseFirestore.instance
            .collection('appointments')
            .where('email', isEqualTo: email)
            .get();
        for (final doc in snap.docs) {
          allDocs[doc.id] = doc.data()..['id'] = doc.id;
        }
      } else if (mobile != null && mobile.isNotEmpty) {
        final snap = await FirebaseFirestore.instance
            .collection('appointments')
            .where('mobile', isEqualTo: mobile)
            .get();
        for (final doc in snap.docs) {
          allDocs[doc.id] = doc.data()..['id'] = doc.id;
        }
      }

      // ── Parse and sort into upcoming / past ─────────────────
      final upcoming = <Map<String, dynamic>>[];
      final past = <Map<String, dynamic>>[];

      for (final data in allDocs.values) {
        // Parse "DD MMM" → separate day & month for the date badge
        final dateStr = data['date'] as String? ?? '';
        final parts = dateStr.split(' ');
        if (parts.length >= 2) {
          data['day'] = parts[0];
          data['month'] = parts[1].toUpperCase();
        }

        final status = data['status'] as String? ?? 'pending';
        if (status == 'completed' || status == 'cancelled') {
          past.add(data);
        } else {
          upcoming.add(data);
        }
      }

      if (mounted) {
        setState(() {
          _upcomingAppointments = upcoming;
          _pastAppointments = past;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── Cancel appointment ────────────────────────────────────
  Future<void> _cancelAppointment(String id) async {
    try {
      final batch = FirebaseFirestore.instance.batch();
      batch.update(
        FirebaseFirestore.instance.collection('appointments').doc(id),
        {'status': 'cancelled'},
      );
      batch.update(
        FirebaseFirestore.instance.collection('appointment_slots').doc(id),
        {'status': 'cancelled'},
      );
      await batch.commit();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Appointment cancelled.'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
      );
      _loadAppointments();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  void _showAppointmentDetails(Map<String, dynamic> appointment) {
    Widget detailRow(IconData icon, String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    String valueOf(String key) {
      final value = appointment[key]?.toString().trim() ?? '';
      return value.isEmpty ? 'Not provided' : value;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.glassStrong,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const GlassIconBadge(
                    icon: CupertinoIcons.doc_text_fill,
                    size: 44,
                    radius: 14,
                    iconSize: 22,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Appointment details',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  GlassRoundButton(
                    icon: CupertinoIcons.xmark,
                    size: 36,
                    semanticLabel: 'Close details',
                    onTap: () => Navigator.pop(dialogContext),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              detailRow(CupertinoIcons.calendar_today, 'Date and time',
                  '${valueOf('date')} • ${valueOf('time')}'),
              detailRow(CupertinoIcons.person_2_fill, 'Counsellor',
                  valueOf('counsellor')),
              detailRow(
                  CupertinoIcons.book_fill, 'Session', valueOf('session')),
              detailRow(CupertinoIcons.building_2_fill, 'Department',
                  valueOf('department')),
              detailRow(CupertinoIcons.person_fill, 'Year', valueOf('year')),
              detailRow(CupertinoIcons.checkmark_circle, 'Status',
                  _capitalise(valueOf('status'))),
              const SizedBox(height: 6),
              GlassSecondaryButton(
                label: 'Close',
                height: 44,
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return AppColors.green;
      case 'pending':
        return AppColors.orange;
      case 'completed':
        return AppColors.blue;
      case 'cancelled':
        return AppColors.red;
      default:
        return AppColors.grey;
    }
  }

  String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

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
          'My Appointments',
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
              onTap: _loadAppointments,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              children: [
                // ── Frosted segmented tabs ──────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: GlassPanel(
                    radius: 20,
                    blur: 18,
                    padding: const EdgeInsets.all(5),
                    child: Row(
                      children: [
                        _GlassTabButton(
                          label:
                              'Upcoming (${_upcomingAppointments.length})',
                          selected: true,
                          controller: _tabController,
                          index: 0,
                        ),
                        _GlassTabButton(
                          label: 'Past (${_pastAppointments.length})',
                          selected: false,
                          controller: _tabController,
                          index: 1,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // ── Upcoming Tab ──
                      _upcomingAppointments.isEmpty
                          ? _buildEmpty(
                              'No upcoming appointments',
                              'Book a session to get started',
                              CupertinoIcons.calendar)
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                              itemCount: _upcomingAppointments.length,
                              itemBuilder: (context, index) {
                                final appt = _upcomingAppointments[index];
                                return _UpcomingCard(
                                  appointment: appt,
                                  statusColor: _statusColor(
                                      appt['status'] ?? 'pending'),
                                  statusLabel: _capitalise(
                                      appt['status'] ?? 'pending'),
                                  onCancel: () =>
                                      _cancelAppointment(appt['id']),
                                  onViewDetails: () =>
                                      _showAppointmentDetails(appt),
                                );
                              },
                            ),

                      // ── Past Tab ──
                      _pastAppointments.isEmpty
                          ? _buildEmpty(
                              'No past appointments',
                              'Your session history will appear here',
                              CupertinoIcons.time)
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                              itemCount: _pastAppointments.length,
                              itemBuilder: (context, index) {
                                final appt = _pastAppointments[index];
                                return _PastCard(
                                  appointment: appt,
                                  statusColor: _statusColor(
                                      appt['status'] ?? 'completed'),
                                  statusLabel: _capitalise(
                                      appt['status'] ?? 'completed'),
                                  onViewDetails: () =>
                                      _showAppointmentDetails(appt),
                                );
                              },
                            ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmpty(String message, String hint, IconData icon) {
    return Center(
      child: GlassPanel(
        radius: 26,
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassIconBadge(
              icon: icon,
              size: 62,
              radius: 20,
              iconSize: 30,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// Frosted segmented control item that drives the parent TabController.
class _GlassTabButton extends StatelessWidget {
  const _GlassTabButton({
    required this.label,
    required this.selected,
    required this.controller,
    required this.index,
  });

  final String label;
  final bool selected;
  final TabController controller;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final active = controller.index == index;
          return GestureDetector(
            onTap: () => controller.animateTo(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: active
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF6D28D9), AppColors.primary],
                      )
                    : null,
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: active ? Colors.white : AppColors.grey,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  final Map<String, dynamic> appointment;
  final Color statusColor;
  final String statusLabel;
  final VoidCallback onCancel;
  final VoidCallback onViewDetails;

  const _UpcomingCard({
    required this.appointment,
    required this.statusColor,
    required this.statusLabel,
    required this.onCancel,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassPanel(
        radius: 24,
        blur: 18,
        padding: const EdgeInsets.all(17),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Date badge ──
                Container(
                  width: 54,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primary.withValues(alpha: 0.18),
                        AppColors.primary.withValues(alpha: 0.06),
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        appointment['month'] ?? '',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        appointment['day'] ?? '',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appointment['session'] ?? 'Counselling Session',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          const Icon(CupertinoIcons.time,
                              size: 13, color: AppColors.grey),
                          const SizedBox(width: 5),
                          Text(
                            appointment['time'] ?? '',
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(CupertinoIcons.person,
                              size: 13, color: AppColors.grey),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              appointment['counsellor'] ?? '',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GlassPill(
                        label: statusLabel,
                        color: statusColor,
                        dense: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: AppColors.hairline, height: 1),
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: GlassPrimaryButton(
                    label: 'View details',
                    height: 44,
                    onPressed: onViewDetails,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red,
                        side: BorderSide(
                          color: AppColors.red.withValues(alpha: 0.55),
                          width: 1.4,
                        ),
                        backgroundColor: Colors.white.withValues(alpha: 0.45),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PastCard extends StatelessWidget {
  final Map<String, dynamic> appointment;
  final Color statusColor;
  final String statusLabel;
  final VoidCallback onViewDetails;

  const _PastCard({
    required this.appointment,
    required this.statusColor,
    required this.statusLabel,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final name = appointment['studentName'] ?? 'Student';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'S';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassPanel(
        radius: 24,
        blur: 18,
        padding: const EdgeInsets.all(17),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primary.withValues(alpha: 0.20),
                        AppColors.primary.withValues(alpha: 0.07),
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appointment['session'] ?? 'Counselling Session',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${appointment['date'] ?? ''} • ${appointment['time'] ?? ''}',
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 9),
                      GlassPill(
                        label: statusLabel,
                        color: statusColor,
                        dense: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: onViewDetails,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    width: 1.4,
                  ),
                  backgroundColor: Colors.white.withValues(alpha: 0.45),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text(
                  'View Details',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
