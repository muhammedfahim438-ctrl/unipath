import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/admin/appointment_manager_screen.dart';

class AssessmentScreen extends StatefulWidget {
  const AssessmentScreen({super.key});

  @override
  State<AssessmentScreen> createState() =>
      _AdminAssessmentScreenState();
}

class _AdminAssessmentScreenState extends State<AssessmentScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String? _selectedDept;
  List<Map<String, dynamic>> _departments = [];
  bool _isLoading = true;
  String? _loadError;
  String _selectedCounsellorDept = 'All';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final studentsSnap = await FirebaseFirestore.instance
          .collection('students')
          .get();

      final deptMap = <String, List<Map<String, dynamic>>>{};
      for (final doc in studentsSnap.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        final dept = data['department']?.toString() ?? 'Unknown';
        deptMap[dept] = [...(deptMap[dept] ?? []), data];
      }

      final depts = deptMap.entries.map((e) => {
        'name': e.key,
        'students': e.value.length,
        'data': e.value,
      }).toList();

      depts.sort((a, b) =>
          (b['students'] as int).compareTo(a['students'] as int));

      if (mounted) {
        setState(() {
          _departments = depts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError =
              'Student records could not be loaded. Check your connection and try again.';
          _isLoading = false;
        });
      }
    }
  }

  IconData _deptIcon(String dept) {
    if (dept.contains('Computer') || dept.contains('BCA')) {
      return CupertinoIcons.desktopcomputer;
    } else if (dept.contains('IOT') || dept.contains('Internet')) {
      return CupertinoIcons.antenna_radiowaves_left_right;
    } else if (dept.contains('Bio') ||
        dept.contains('Food') ||
        dept.contains('Micro')) {
      return CupertinoIcons.lab_flask_solid;
    } else if (dept.contains('BBA') || dept.contains('Management')) {
      return CupertinoIcons.briefcase_fill;
    } else if (dept.contains('Commerce') || dept.contains('Com')) {
      return CupertinoIcons.building_2_fill;
    } else if (dept.contains('Forensic') || dept.contains('Criminology')) {
      return CupertinoIcons.shield_lefthalf_fill;
    } else if (dept.contains('Psychology')) {
      return CupertinoIcons.heart_fill;
    } else if (dept.contains('Fashion') ||
        dept.contains('Visual') ||
        dept.contains('CS & HM')) {
      return CupertinoIcons.paintbrush_fill;
    } else {
      return CupertinoIcons.book_fill;
    }
  }

  Color _deptColor(int index) {
    final colors = [
      AppColors.primary,
      AppColors.blue,
      AppColors.green,
      AppColors.orange,
      AppColors.red,
    ];
    return colors[index % colors.length];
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
            onTap: () {
              if (_selectedDept != null) {
                setState(() => _selectedDept = null);
              } else {
                Navigator.pop(context);
              }
            },
          ),
        ),
        title: const Text(
          'Assessment',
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
              onTap: _loadData,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Frosted segmented tabs ──────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
            child: GlassPanel(
              radius: 20,
              blur: 18,
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  _GlassTabButton(
                    label: 'Department',
                    icon: CupertinoIcons.building_2_fill,
                    index: 0,
                    controller: _tabController,
                  ),
                  _GlassTabButton(
                    label: 'Appointments',
                    icon: CupertinoIcons.calendar,
                    index: 1,
                    controller: _tabController,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary))
                : _loadError != null
                    ? Center(child: _buildErrorState())
                    : TabBarView(
                    controller: _tabController,
                    children: [
                      _selectedDept == null
                          ? _buildDepartmentList()
                          : _buildStudentTable(),
                      _buildViewAppointment(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return GlassPanel(
      radius: 26,
      padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GlassIconBadge(
            icon: CupertinoIcons.wifi_exclamationmark,
            size: 62,
            radius: 20,
            iconSize: 28,
          ),
          const SizedBox(height: 16),
          const Text(
            'Could not load students',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _loadError ?? 'Student records could not be loaded.',
            textAlign: TextAlign.center,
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
            onPressed: _loadData,
          ),
        ],
      ),
    );
  }

  // ── Department List ────────────────────────────────────────
  Widget _buildDepartmentList() {
    if (_departments.isEmpty) {
      return Center(
        child: GlassPanel(
          radius: 26,
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              GlassIconBadge(
                icon: CupertinoIcons.building_2_fill,
                size: 62,
                radius: 20,
                iconSize: 28,
              ),
              SizedBox(height: 16),
              Text(
                'No departments found',
                style: TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      itemCount: _departments.length,
      itemBuilder: (context, index) {
        final dept = _departments[index];
        final color = _deptColor(index);
        return Padding(
          padding: const EdgeInsets.only(bottom: 11),
          child: GlassPanel(
            radius: 22,
            blur: 18,
            padding: const EdgeInsets.all(15),
            onTap: () => setState(() => _selectedDept = dept['name']),
            semanticLabel:
                'Open ${dept['name']}, ${dept['students']} students',
            child: Row(
              children: [
                GlassIconBadge(
                  icon: _deptIcon(dept['name']),
                  color: color,
                  size: 46,
                  radius: 14,
                  iconSize: 22,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dept['name'],
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${dept['students']} students',
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(CupertinoIcons.chevron_forward,
                    color: AppColors.grey, size: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Student Table ──────────────────────────────────────────
  Widget _buildStudentTable() {
    final dept = _departments.firstWhere(
      (d) => d['name'] == _selectedDept,
      orElse: () => {},
    );
    final students = (dept['data'] as List<Map<String, dynamic>>?) ?? [];

    return Column(
      children: [
        // Department dropdown
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: GlassPanel(
            radius: 20,
            blur: 18,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 2),
            child: Row(
              children: [
                const Icon(CupertinoIcons.building_2_fill,
                    size: 16, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedDept,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(20),
                      dropdownColor: Colors.white,
                      icon: const Icon(CupertinoIcons.chevron_down,
                          size: 16, color: AppColors.primary),
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      items: _departments
                          .map((d) => DropdownMenuItem<String>(
                              value: d['name'],
                              child: Text(d['name'],
                                  overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedDept = val),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Table
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(
                      vertical: 11, horizontal: 13),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: AppColors.primary.withValues(alpha: 0.10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.16),
                    ),
                  ),
                  child: const Row(
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(
                          'S.No',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Name',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Year',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Mobile',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Student rows
                ...List.generate(students.length, (i) {
                  final s = students[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassPanel(
                      radius: 16,
                      blur: 14,
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 13),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 36,
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: AppColors.grey,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              s['name'] ?? 'Unknown',
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              s['year'] ?? '-',
                              style: const TextStyle(
                                color: AppColors.grey,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              s['mobile'] ?? '-',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontSize: 10.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 14),

                // Summary
                GlassPanel(
                  radius: 20,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text(
                            '${students.length}',
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 19,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const Text(
                            'Students',
                            style: TextStyle(
                                color: AppColors.grey, fontSize: 10.5),
                          ),
                        ],
                      ),
                      Container(
                        width: 1,
                        height: 32,
                        color: AppColors.hairline,
                      ),
                      Flexible(
                        child: Column(
                          children: [
                            Text(
                              _selectedDept ?? '',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            const Text(
                              'Department',
                              style: TextStyle(
                                  color: AppColors.grey, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── View Appointment ───────────────────────────────────────
  Widget _buildViewAppointment() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassPanel(
            radius: 20,
            blur: 18,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 2),
            child: Row(
              children: [
                const Icon(CupertinoIcons.building_2_fill,
                    size: 16, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCounsellorDept,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(20),
                      dropdownColor: Colors.white,
                      items: [
                        'All',
                        ..._departments.map((d) => d['name'].toString())
                      ]
                          .map((d) => DropdownMenuItem(
                              value: d,
                              child:
                                  Text(d, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (val) => setState(
                          () => _selectedCounsellorDept = val ?? 'All'),
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 13,
                      ),
                      icon: const Icon(CupertinoIcons.chevron_down,
                          size: 16, color: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const GlassSectionTitle(
            title: 'Counsellors',
            subtitle: 'Tap a counsellor to see their sessions',
          ),
          const SizedBox(height: 14),

          ...['Dr. Michel', 'Dr. Seethru', 'Dr. Mithra'].map(
            (name) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: GlassPanel(
                radius: 20,
                blur: 18,
                padding: const EdgeInsets.symmetric(
                    horizontal: 15, vertical: 13),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AppointmentManagerScreen(
                      counsellorFilter: name,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    GlassIconBadge(
                      icon: CupertinoIcons.person_crop_circle_fill,
                      size: 44,
                      radius: 22,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Icon(CupertinoIcons.chevron_forward,
                        color: AppColors.grey, size: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassTabButton extends StatelessWidget {
  const _GlassTabButton({
    required this.label,
    required this.icon,
    required this.index,
    required this.controller,
  });

  final String label;
  final IconData icon;
  final int index;
  final TabController controller;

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
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon,
                      size: 13,
                      color: active ? Colors.white : AppColors.grey),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: active ? Colors.white : AppColors.grey,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
