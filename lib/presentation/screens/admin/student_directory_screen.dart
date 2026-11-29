import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';

class StudentDirectoryScreen extends StatefulWidget {
  const StudentDirectoryScreen({super.key});

  @override
  State<StudentDirectoryScreen> createState() => _AdminStudentsScreenState();
}

class _AdminStudentsScreenState extends State<StudentDirectoryScreen> {
  List<Map<String, dynamic>> _allStudents = [];
  List<Map<String, dynamic>> _filteredStudents = [];
  bool _isLoading = true;
  final _searchController = TextEditingController();
  String _selectedDept = 'All';
  List<String> _departments = ['All'];

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _searchController.addListener(_filterStudents);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    setState(() => _isLoading = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('students')
          .get();

      final students = snap.docs
          .map((d) => {...d.data(), 'id': d.id})
          .toList();

      final depts = students
          .map((s) => s['department']?.toString() ?? '')
          .where((d) => d.isNotEmpty)
          .toSet()
          .toList()
        ..sort();

      setState(() {
        _allStudents = students;
        _filteredStudents = students;
        _departments = ['All', ...depts];
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _filterStudents() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredStudents = _allStudents.where((s) {
        final name = (s['name'] ?? '').toString().toLowerCase();
        final dept = (s['department'] ?? '').toString();
        final matchesSearch = query.isEmpty ||
            name.contains(query) ||
            dept.toLowerCase().contains(query);
        final matchesDept = _selectedDept == 'All' || dept == _selectedDept;
        return matchesSearch && matchesDept;
      }).toList();
    });
  }

  void _onDeptChanged(String? dept) {
    setState(() => _selectedDept = dept ?? 'All');
    _filterStudents();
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
          'Students',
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
              onTap: _loadStudents,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search + filters ─────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Column(
              children: [
                GlassPanel(
                  radius: 20,
                  blur: 18,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 2),
                  child: Row(
                    children: [
                      const Icon(CupertinoIcons.search,
                          color: AppColors.primary, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search by name or department…',
                            hintStyle: TextStyle(
                              color: AppColors.grey.withValues(alpha: 0.7),
                              fontSize: 13.5,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                      if (_searchController.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            _filterStudents();
                          },
                          child: const Icon(CupertinoIcons.xmark_circle_fill,
                              color: AppColors.grey, size: 17),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 34,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _departments.length,
                    itemBuilder: (context, i) {
                      final dept = _departments[i];
                      final selected = dept == _selectedDept;
                      return GestureDetector(
                        onTap: () => _onDeptChanged(dept),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 15, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: selected
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFF6D28D9),
                                      AppColors.primary
                                    ],
                                  )
                                : null,
                            color: selected
                                ? null
                                : Colors.white.withValues(alpha: 0.55),
                            border: Border.all(
                              color: selected
                                  ? Colors.transparent
                                  : Colors.white.withValues(alpha: 0.8),
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.25),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            dept,
                            style: TextStyle(
                              color:
                                  selected ? Colors.white : AppColors.grey,
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 6),
            child: Row(
              children: [
                GlassPill(
                  label: '${_filteredStudents.length} students',
                  icon: CupertinoIcons.person_2_fill,
                  dense: true,
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary))
                : _filteredStudents.isEmpty
                    ? const Center(
                        child: Text(
                          'No students found',
                          style: TextStyle(color: AppColors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 30),
                        itemCount: _filteredStudents.length,
                        itemBuilder: (context, i) {
                          final s = _filteredStudents[i];
                          return _buildStudentCard(s);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(Map<String, dynamic> s) {
    final name = s['name'] ?? 'Unknown';
    final dept = s['department'] ?? '';
    final year = s['year'] ?? '';
    final mobile = s['mobile'] ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GlassPanel(
        radius: 20,
        blur: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentDetailScreen(student: s),
          ),
        ),
        child: Row(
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
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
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
                    name,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$dept ${year.isNotEmpty ? "• $year" : ""}',
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 11.5,
                    ),
                  ),
                  if (mobile.toString().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      mobile.toString(),
                      style: TextStyle(
                        color: AppColors.grey.withValues(alpha: 0.85),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(CupertinoIcons.chevron_forward,
                color: AppColors.grey, size: 16),
          ],
        ),
      ),
    );
  }
}

// ─── Student Detail Screen ─────────────────────────────────────
class StudentDetailScreen extends StatefulWidget {
  final Map<String, dynamic> student;

  const StudentDetailScreen({super.key, required this.student});

  @override
  State<StudentDetailScreen> createState() =>
      _AdminStudentDetailScreenState();
}

class _AdminStudentDetailScreenState extends State<StudentDetailScreen> {
  Map<String, dynamic>? _quizResult;
  List<Map<String, dynamic>> _appointments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final mobile = AuthService.normalizeMobile(
        widget.student['mobile']?.toString() ?? '');
    final email = (widget.student['email'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    try {
      // Result docs are keyed by the lowercase email or normalized mobile.
      if (email.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('learning_style_results')
            .doc(email)
            .get();
        if (doc.exists) {
          _quizResult = doc.data() as Map<String, dynamic>;
        }
      }

      if (_quizResult == null && mobile.isNotEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('learning_style_results')
            .doc(mobile)
            .get();
        if (doc.exists) {
          _quizResult = doc.data() as Map<String, dynamic>;
        }
      }

      // Load appointments by mobile
      QuerySnapshot apptSnap = await FirebaseFirestore.instance
          .collection('appointments')
          .where('mobile', isEqualTo: mobile)
          .get();

      if (apptSnap.docs.isEmpty && email.isNotEmpty) {
        apptSnap = await FirebaseFirestore.instance
            .collection('appointments')
            .where('email', isEqualTo: email)
            .get();
      }

      setState(() {
        _appointments = apptSnap.docs
            .map((d) => d.data() as Map<String, dynamic>)
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final name = s['name'] ?? 'Unknown';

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
        title: Text(
          name.toString(),
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSection(
                    'Personal Information',
                    CupertinoIcons.person_fill,
                    AppColors.primary,
                    [
                      _buildInfoRow('Name', s['name']),
                      _buildInfoRow('Mobile', s['mobile']),
                      _buildInfoRow('Email', s['email']),
                      _buildInfoRow('Gender', s['gender']),
                      _buildInfoRow('Date of Birth', s['dob']),
                      _buildInfoRow('Department', s['department']),
                      _buildInfoRow('Year', s['year']),
                      _buildInfoRow('12th Major', s['major12th']),
                      _buildInfoRow('Year of Passing', s['yearOfPassing']),
                      _buildInfoRow('Parent Contact', s['parentContact']),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildSection(
                    'Learning Style Quiz',
                    CupertinoIcons.lightbulb_fill,
                    AppColors.blue,
                    _quizResult == null
                        ? [
                            const Padding(
                              padding: EdgeInsets.all(8),
                              child: Text(
                                'No quiz taken yet',
                                style: TextStyle(color: AppColors.grey),
                              ),
                            )
                          ]
                        : [
                            _buildInfoRow(
                                'Dominant Style', _quizResult!['dominant_style']),
                            _buildInfoRow('Score',
                                _quizResult!['score_percent']?.toString()),
                            _buildInfoRow('Visual Score',
                                _quizResult!['visual_score']?.toString()),
                            _buildInfoRow('Auditory Score',
                                _quizResult!['auditory_score']?.toString()),
                            _buildInfoRow('Kinesthetic Score',
                                _quizResult!['kinesthetic_score']?.toString()),
                          ],
                  ),
                  const SizedBox(height: 14),
                  _buildSection(
                    'Counselling History (${_appointments.length})',
                    CupertinoIcons.calendar,
                    AppColors.green,
                    _appointments.isEmpty
                        ? [
                            const Padding(
                              padding: EdgeInsets.all(8),
                              child: Text(
                                'No appointments yet',
                                style: TextStyle(color: AppColors.grey),
                              ),
                            )
                          ]
                        : _appointments
                            .map(
                              (a) => Container(
                                margin: const EdgeInsets.only(bottom: 9),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.7),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildInfoRow('Date', a['date']),
                                    _buildInfoRow('Time', a['time']),
                                    _buildInfoRow('Status', a['status']),
                                    _buildInfoRow('Reason', a['reason']),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSection(
      String title, IconData icon, Color color, List<Widget> children) {
    return GlassPanel(
      radius: 24,
      blur: 18,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlassIconBadge(icon: icon, color: color, size: 34, radius: 11, iconSize: 16),
              const SizedBox(width: 9),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: AppColors.hairline, height: 1),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 122,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value?.toString() ?? '-',
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
