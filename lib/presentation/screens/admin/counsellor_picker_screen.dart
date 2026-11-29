import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/admin/appointment_manager_screen.dart';

// ─────────────────────────────────────────
//  Admin — Select Counsellor
//
//  Shown when admin taps "Appointments" from the dashboard.
//  Admin picks a counsellor (or "All Counsellors") and is taken
//  to AppointmentManagerScreen filtered accordingly.
// ─────────────────────────────────────────

class CounsellorPickerScreen extends StatelessWidget {
  const CounsellorPickerScreen({super.key});

  static const List<String> counsellors = [
    'Showmiya SHA',
    'Dr. Rekha B. Raveendran',
    'Ms. Nivedha S',
    'Mr. Kiran Prasadh',
    'Mr. Dhanush Prabhu Ram P K',
  ];

  static const Map<String, String> titles = {
    'Showmiya SHA': 'Assistant Professor & HoD',
    'Dr. Rekha B. Raveendran': 'Assistant Professor',
    'Ms. Nivedha S': 'Assistant Professor',
    'Mr. Kiran Prasadh': 'Assistant Professor',
    'Mr. Dhanush Prabhu Ram P K': 'Assistant Professor',
  };

  void _openAppointments(BuildContext context, String? counsellor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AppointmentManagerScreen(counsellorFilter: counsellor),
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
          padding: const EdgeInsets.only(left: 16),
          child: GlassRoundButton(
            icon: CupertinoIcons.arrow_left,
            size: 38,
            onTap: () => Navigator.pop(context),
          ),
        ),
        title: const Text(
          'Appointments',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 34),
        children: [
          // ── All counsellors ─────────────────────────
          _CounsellorTile(
            name: 'All Counsellors',
            subtitle: 'View every appointment',
            icon: CupertinoIcons.person_3_fill,
            highlight: true,
            onTap: () => _openAppointments(context, null),
          ),
          const SizedBox(height: 26),

          const GlassSectionTitle(
            title: 'Counsellors',
            subtitle: 'Pick one to filter their sessions',
          ),
          const SizedBox(height: 14),

          ...counsellors.map(
            (name) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: _CounsellorTile(
                name: name,
                subtitle: titles[name] ?? '',
                icon: CupertinoIcons.person_crop_circle_fill,
                onTap: () => _openAppointments(context, name),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CounsellorTile extends StatelessWidget {
  final String name;
  final String subtitle;
  final IconData icon;
  final bool highlight;
  final VoidCallback onTap;

  const _CounsellorTile({
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = Row(
      children: [
        GlassIconBadge(
          icon: icon,
          size: 48,
          radius: 15,
          iconSize: 23,
          color: highlight ? Colors.white : AppColors.primary,
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: TextStyle(
                  color: highlight ? Colors.white : AppColors.primaryDark,
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: highlight
                        ? Colors.white.withValues(alpha: 0.82)
                        : AppColors.grey,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        Icon(
          CupertinoIcons.chevron_forward,
          color: highlight
              ? Colors.white.withValues(alpha: 0.85)
              : AppColors.grey,
          size: 16,
        ),
      ],
    );

    if (highlight) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6D28D9), AppColors.primary],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: content,
        ),
      );
    }

    return GlassPanel(
      radius: 22,
      blur: 18,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: content,
    );
  }
}
