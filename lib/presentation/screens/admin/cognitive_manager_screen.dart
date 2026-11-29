import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';

// ─────────────────────────────────────────
//  Admin Cognitive Screen
// ─────────────────────────────────────────

class CognitiveManagerScreen extends StatefulWidget {
  const CognitiveManagerScreen({super.key});

  @override
  State<CognitiveManagerScreen> createState() => _AdminCognitiveScreenState();
}

class _AdminCognitiveScreenState extends State<CognitiveManagerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentTab = 0;

  List<Map<String, dynamic>> _results = [];
  bool _loadingResults = true;
  String _searchQuery = '';
  String _filterDept = 'All';
  List<String> _departments = ['All'];

  List<Map<String, dynamic>> _questions = [];
  bool _loadingQuestions = true;

  final _questionController = TextEditingController();
  String _selectedDomain = 'Attention & Concentration';
  bool _addingQuestion = false;

  static const List<String> _domains = [
    'Attention & Concentration',
    'Memory & Learning',
    'Logical Reasoning & Problem Solving',
    'Analytical Thinking',
    'Decision Making',
    'Emotional Intelligence',
    'Creativity & Adaptability',
    'Self-Awareness & Growth Mindset',
  ];

  static const Map<String, Color> _domainColors = {
    'Attention & Concentration': Color(0xFF7C3AED),
    'Memory & Learning': Color(0xFF2563EB),
    'Logical Reasoning & Problem Solving': Color(0xFF059669),
    'Analytical Thinking': Color(0xFFD97706),
    'Decision Making': Color(0xFFDC2626),
    'Emotional Intelligence': Color(0xFFDB2777),
    'Creativity & Adaptability': Color(0xFF0891B2),
    'Self-Awareness & Growth Mindset': Color(0xFF65A30D),
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() => _currentTab = _tabController.index);
    });
    _loadResults();
    _loadQuestions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _loadResults() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('cognitive_results')
          .orderBy('createdAt', descending: true)
          .get();

      // Fetch all students once, keyed by both identity forms used for
      // cognitive_results doc IDs (lowercase email or normalized mobile).
      final studentsSnap = await FirebaseFirestore.instance
          .collection('students')
          .get();
      final studentsByIdentity = <String, Map<String, dynamic>>{};
      for (final d in studentsSnap.docs) {
        final student = {...d.data(), 'id': d.id};
        studentsByIdentity[d.id] = student;
        final mob = (d.data()['mobile'] as String? ?? '').toString().trim();
        if (mob.isNotEmpty) studentsByIdentity[mob] = student;
        final email = (d.data()['email'] as String? ?? '')
            .toString()
            .trim()
            .toLowerCase();
        if (email.isNotEmpty) studentsByIdentity[email] = student;
      }

      final results = snapshot.docs.map((d) {
        final data = <String, dynamic>{...d.data(), 'id': d.id};
        final student = studentsByIdentity[d.id];
        if (student != null) {
          data['name'] = student['name'] ?? data['name'];
          data['mobile'] = student['mobile'] ?? data['mobile'];
          data['department'] = student['department'] ?? data['department'];
          data['year'] = student['year'] ?? data['year'];
          data['email'] = student['email'] ?? data['email'];
        }
        return data;
      }).toList();

      final depts = <String>{'All'};
      for (final r in results) {
        final dept = r['department'] as String? ?? '';
        if (dept.isNotEmpty) depts.add(dept);
      }

      if (mounted) {
        setState(() {
          _results = results;
          _departments = depts.toList()..sort();
          _loadingResults = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingResults = false);
    }
  }

  Future<void> _loadQuestions() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('cognitive_questions')
          .orderBy('order')
          .get();

      if (mounted) {
        setState(() {
          _questions =
              snapshot.docs.map((d) => {...d.data(), 'id': d.id}).toList();
          _loadingQuestions = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingQuestions = false);
    }
  }

  Future<void> _addQuestion() async {
    final text = _questionController.text.trim();
    if (text.isEmpty) {
      _showSnack('Please enter a question.');
      return;
    }

    setState(() => _addingQuestion = true);
    try {
      final nextOrder = _questions.isEmpty
          ? 1
          : (_questions
                  .map((q) => q['order'] as int? ?? 0)
                  .reduce((a, b) => a > b ? a : b) +
              1);

      await FirebaseFirestore.instance.collection('cognitive_questions').add({
        'text': text,
        'domain': _selectedDomain,
        'order': nextOrder,
        'options': ['Strongly Disagree', 'Disagree', 'Agree', 'Strongly Agree'],
        'scores': [1, 2, 3, 4],
        'createdAt': FieldValue.serverTimestamp(),
      });

      _questionController.clear();
      await _loadQuestions();
      _showSnack('Question added successfully!');
    } catch (e) {
      _showSnack(friendlyError(e));
    }
    if (mounted) setState(() => _addingQuestion = false);
  }

  Future<void> _deleteQuestion(String id, String text) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.red.withValues(alpha: 0.18),
                    AppColors.red.withValues(alpha: 0.05),
                  ],
                ),
                border: Border.all(
                  color: AppColors.red.withValues(alpha: 0.26),
                ),
              ),
              child: const Icon(CupertinoIcons.trash_fill,
                  color: AppColors.red, size: 32),
            ),
            const SizedBox(height: 16),
            const Text(
              'Delete Question',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Are you sure you want to delete:\n\n"$text"',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: AppColors.grey),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: GlassSecondaryButton(
                    label: 'Cancel',
                    height: 48,
                    onPressed: () => Navigator.pop(dialogContext, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red,
                        backgroundColor: AppColors.red.withValues(alpha: 0.10),
                        side: BorderSide(
                          color: AppColors.red.withValues(alpha: 0.45),
                          width: 1.4,
                        ),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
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

    if (confirm != true) return;
    try {
      await FirebaseFirestore.instance
          .collection('cognitive_questions')
          .doc(id)
          .delete();
      await _loadQuestions();
      _showSnack('Question deleted.');
    } catch (e) {
      _showSnack(friendlyError(e));
    }
  }

  Future<void> _downloadCSV() async {
    if (_results.isEmpty) {
      _showSnack('No results to export.');
      return;
    }

    final buffer = StringBuffer();
    buffer.writeln(
        'Name,Mobile,Email,Department,Year,Total Score,Max Score,Percentage,Level,'
        'Attention & Concentration,Memory & Learning,Logical Reasoning & Problem Solving,'
        'Analytical Thinking,Decision Making,Emotional Intelligence,'
        'Creativity & Adaptability,Self-Awareness & Growth Mindset,Date');

    for (final r in _results) {
      final score = r['totalScore'] as int? ?? 0;
      final max = r['maxScore'] as int? ?? 80;
      final pct = (score / max * 100).round();
      final level = _getLevel(score);
      final ds = r['domainScores'] as Map<String, dynamic>? ?? {};

      String cell(String key) =>
          '"${(r[key] ?? '').toString().replaceAll('"', '""')}"';
      String domain(String d) => '"${ds[d] ?? 0}"';

      buffer.writeln(
        '${cell('name')},${cell('mobile')},${cell('email')},'
        '${cell('department')},${cell('year')},'
        '"$score","$max","$pct%","$level",'
        '${domain('Attention & Concentration')},'
        '${domain('Memory & Learning')},'
        '${domain('Logical Reasoning & Problem Solving')},'
        '${domain('Analytical Thinking')},'
        '${domain('Decision Making')},'
        '${domain('Emotional Intelligence')},'
        '${domain('Creativity & Adaptability')},'
        '${domain('Self-Awareness & Growth Mindset')},'
        '"${r['date'] ?? ''}"',
      );
    }

    final csvString = buffer.toString();
    if (kIsWeb) {
      _showSnack('Use the desktop browser to download CSV.');
    } else {
      try {
        final dir = await getTemporaryDirectory();
        final fileName =
            'cognitive_results_${DateTime.now().toIso8601String().substring(0, 10)}.csv';
        final file = File('${dir.path}/$fileName');
        await file.writeAsString(csvString);
        await SharePlus.instance.share(
          ShareParams(
              files: [XFile(file.path)],
              text: 'Cognitive Assessment Results'),
        );
      } catch (e) {
        _showSnack(friendlyError(e));
      }
    }

    _showSnack('CSV downloaded!');
  }

  String _getLevel(int score) {
    if (score >= 65) return 'Advanced';
    if (score >= 50) return 'Strong';
    if (score >= 35) return 'Developing';
    return 'Support Required';
  }

  Color _getLevelColor(int score) {
    if (score >= 65) return const Color(0xFF059669);
    if (score >= 50) return const Color(0xFF2563EB);
    if (score >= 35) return const Color(0xFFD97706);
    return const Color(0xFFDC2626);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredResults {
    return _results.where((r) {
      final name = (r['name'] as String? ?? '').toLowerCase();
      final mobile = (r['mobile'] as String? ?? '').toLowerCase();
      final dept = (r['department'] as String? ?? '');
      final matchSearch = _searchQuery.isEmpty ||
          name.contains(_searchQuery.toLowerCase()) ||
          mobile.contains(_searchQuery.toLowerCase());
      final matchDept = _filterDept == 'All' || dept == _filterDept;
      return matchSearch && matchDept;
    }).toList();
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
          'Cognitive Assessment',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          if (_currentTab == 0) ...[
            GlassRoundButton(
              icon: CupertinoIcons.refresh,
              size: 38,
              onTap: () {
                setState(() => _loadingResults = true);
                _loadResults();
              },
            ),
            const SizedBox(width: 8),
            GlassRoundButton(
              icon: CupertinoIcons.arrow_down_to_line,
              size: 38,
              onTap: _downloadCSV,
            ),
            const SizedBox(width: 16),
          ],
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
                    label: 'Results',
                    icon: CupertinoIcons.chart_bar_fill,
                    index: 0,
                    controller: _tabController,
                  ),
                  _GlassTabButton(
                    label: 'Questions',
                    icon: CupertinoIcons.list_bullet,
                    index: 1,
                    controller: _tabController,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildResultsTab(),
                _buildQuestionsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsTab() {
    if (_loadingResults) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }

    final filtered = _filteredResults;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Column(
            children: [
              // ── Stat boxes ──
              Row(
                children: [
                  _StatBox(
                    label: 'Total',
                    value: '${_results.length}',
                    icon: CupertinoIcons.person_2_fill,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  _StatBox(
                    label: 'Advanced',
                    value:
                        '${_results.where((r) => (r['totalScore'] as int? ?? 0) >= 65).length}',
                    icon: CupertinoIcons.checkmark_seal_fill,
                    color: const Color(0xFF059669),
                  ),
                  const SizedBox(width: 10),
                  _StatBox(
                    label: 'Support',
                    value:
                        '${_results.where((r) => (r['totalScore'] as int? ?? 0) < 35).length}',
                    icon: CupertinoIcons.exclamationmark_triangle_fill,
                    color: const Color(0xFFDC2626),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Search ──
              GlassPanel(
                radius: 20,
                blur: 18,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.search,
                        color: AppColors.primary, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _searchQuery = v),
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search by name or mobile…',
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
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // ── Department pills ──
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _departments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final dept = _departments[i];
                    final selected = _filterDept == dept;
                    return GestureDetector(
                      onTap: () => setState(() => _filterDept = dept),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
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
                            fontSize: 11.5,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected ? Colors.white : AppColors.grey,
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
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: GlassPanel(
                    radius: 26,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 34, vertical: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const GlassIconBadge(
                          icon: CupertinoIcons.lightbulb_fill,
                          size: 62,
                          radius: 20,
                          iconSize: 28,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _results.isEmpty
                              ? 'No results yet.\nStudents haven\'t taken the test.'
                              : 'No results match your search.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _ResultCard(
                    result: filtered[i],
                    levelColor:
                        _getLevelColor(filtered[i]['totalScore'] as int? ?? 0),
                    level: _getLevel(filtered[i]['totalScore'] as int? ?? 0),
                    domainColors: _domainColors,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildQuestionsTab() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
            children: [
              // ── Add question ──
              GlassPanel(
                radius: 26,
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(CupertinoIcons.plus,
                            size: 15, color: AppColors.primary),
                        SizedBox(width: 7),
                        Text(
                          'Add New Question',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDomain,
                      decoration: InputDecoration(
                        labelText: 'Cognitive Domain',
                        labelStyle: const TextStyle(
                            fontSize: 12.5, color: AppColors.grey),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.55),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                      ),
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      icon: const Icon(CupertinoIcons.chevron_down,
                          size: 16, color: AppColors.primary),
                      items: _domains
                          .map((d) => DropdownMenuItem(
                                value: d,
                                child: Text(d,
                                    style: const TextStyle(fontSize: 12.5)),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _selectedDomain = v ?? _domains[0]),
                    ),
                    const SizedBox(height: 11),
                    TextField(
                      controller: _questionController,
                      maxLines: 3,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Enter question text…',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: AppColors.grey.withValues(alpha: 0.65),
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.55),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                              color: AppColors.primary, width: 1.6),
                        ),
                        contentPadding: const EdgeInsets.all(14),
                      ),
                    ),
                    const SizedBox(height: 11),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: AppColors.primary.withValues(alpha: 0.08),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.16),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(CupertinoIcons.info_circle_fill,
                              size: 15, color: AppColors.primary),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Options are auto-set: A=Strongly Disagree, B=Disagree, C=Agree, D=Strongly Agree',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.primaryDark,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 13),
                    GlassPrimaryButton(
                      label: _addingQuestion ? 'Adding…' : 'Add Question',
                      icon: CupertinoIcons.plus,
                      height: 50,
                      loading: _addingQuestion,
                      onPressed: _addingQuestion ? null : _addQuestion,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // ── Counts ──
              GlassSectionTitle(
                title: '${_questions.length} Questions',
                subtitle: 'Grouped by cognitive domain',
                action: Row(
                  children: (_domains.map((d) {
                    final count =
                        _questions.where((q) => q['domain'] == d).length;
                    if (count == 0) return const SizedBox.shrink();
                    return Container(
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (_domainColors[d] ?? AppColors.primary)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: _domainColors[d] ?? AppColors.primary,
                        ),
                      ),
                    );
                  }).take(3).toList()),
                ),
              ),
              const SizedBox(height: 14),

              // ── Question list ──
              if (_loadingQuestions)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primary)),
                )
              else if (_questions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: Text(
                      'No questions found.',
                      style: TextStyle(
                        color: AppColors.grey.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
              else
                ...List.generate(_questions.length, (i) {
                  final q = _questions[i];
                  final domain = q['domain'] as String? ?? '';
                  final color = _domainColors[domain] ?? AppColors.primary;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassPanel(
                      radius: 20,
                      blur: 18,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: color.withValues(alpha: 0.12),
                              border: Border.all(
                                color: color.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                '${q['order'] ?? i + 1}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    domain,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  q['text'] as String? ?? '',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.ink,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _deleteQuestion(
                                q['id'] as String, q['text'] as String? ?? ''),
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: AppColors.red.withValues(alpha: 0.10),
                                border: Border.all(
                                  color:
                                      AppColors.red.withValues(alpha: 0.20),
                                ),
                              ),
                              child: const Icon(CupertinoIcons.trash,
                                  color: AppColors.red, size: 15),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Segmented tab ─────────────────────────────────────────────────────────────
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

// ── Result Card ───────────────────────────────────────────────────────────────
class _ResultCard extends StatefulWidget {
  final Map<String, dynamic> result;
  final Color levelColor;
  final String level;
  final Map<String, Color> domainColors;

  const _ResultCard({
    required this.result,
    required this.levelColor,
    required this.level,
    required this.domainColors,
  });

  @override
  State<_ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<_ResultCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final score = r['totalScore'] as int? ?? 0;
    final max = r['maxScore'] as int? ?? 80;
    final pct = (score / max * 100).round();
    final ds = r['domainScores'] as Map<String, dynamic>? ?? {};
    final dm = r['domainMax'] as Map<String, dynamic>? ?? {};

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassPanel(
        radius: 22,
        blur: 18,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            widget.levelColor.withValues(alpha: 0.22),
                            widget.levelColor.withValues(alpha: 0.07),
                          ],
                        ),
                        border: Border.all(
                          color: widget.levelColor.withValues(alpha: 0.26),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          (() {
                            final n = (r['name'] as String? ?? '').trim();
                            return (n.isNotEmpty ? n[0] : 'S').toUpperCase();
                          })(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: widget.levelColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r['name'] as String? ?? 'Unknown',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${r['department'] ?? ''} • Year ${r['year'] ?? ''}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.grey,
                            ),
                          ),
                          const SizedBox(height: 6),
                          GlassPill(
                            label: widget.level,
                            color: widget.levelColor,
                            dense: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$score/$max',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: widget.levelColor,
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          '$pct%',
                          style: TextStyle(
                            fontSize: 10.5,
                            color:
                                widget.levelColor.withValues(alpha: 0.75),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Icon(
                          _expanded
                              ? CupertinoIcons.chevron_up
                              : CupertinoIcons.chevron_down,
                          color: AppColors.grey,
                          size: 16,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_expanded) ...[
              Divider(height: 1, color: AppColors.hairline),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(CupertinoIcons.phone,
                            size: 12, color: AppColors.grey),
                        const SizedBox(width: 4),
                        Text(
                          r['mobile'] as String? ?? '',
                          style: const TextStyle(
                              fontSize: 10.5, color: AppColors.grey),
                        ),
                        const SizedBox(width: 12),
                        const Icon(CupertinoIcons.calendar,
                            size: 12, color: AppColors.grey),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            (r['date'] as String? ?? '').substring(
                                0,
                                (r['date'] as String? ?? '').length > 10
                                    ? 10
                                    : (r['date'] as String? ?? '').length),
                            style: const TextStyle(
                                fontSize: 10.5, color: AppColors.grey),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Domain Breakdown',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...ds.entries.map((e) {
                      final dScore = e.value as int? ?? 0;
                      final dMax = dm[e.key] as int? ?? 4;
                      final dPct = dScore / dMax;
                      final color =
                          widget.domainColors[e.key] ?? AppColors.primary;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    e.key,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppColors.grey),
                                  ),
                                ),
                                Text(
                                  '$dScore/$dMax',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: color,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                value: dPct,
                                minHeight: 6,
                                backgroundColor:
                                    color.withValues(alpha: 0.12),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(color),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Stat Box ──────────────────────────────────────────────────────────────────
class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GlassPanel(
        radius: 20,
        blur: 18,
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
        child: Column(
          children: [
            GlassIconBadge(
              icon: icon,
              color: color,
              size: 32,
              radius: 10,
              iconSize: 16,
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: -0.4,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
