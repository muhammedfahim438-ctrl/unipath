import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/student/cognitive_result_screen.dart';

class CognitiveQuizScreen extends StatefulWidget {
  const CognitiveQuizScreen({super.key});

  @override
  State<CognitiveQuizScreen> createState() => _CognitiveQuizScreenState();
}

class _CognitiveQuizScreenState extends State<CognitiveQuizScreen>
    with SingleTickerProviderStateMixin {
  // ── State ───────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> _questions = [];
  int _currentIndex = 0;
  final Map<int, int> _answers = {}; // questionIndex → score (1-4)
  bool _loading = true;
  bool _submitting = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // Domain color map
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

  static const Map<String, IconData> _domainIcons = {
    'Attention & Concentration': CupertinoIcons.scope,
    'Memory & Learning': CupertinoIcons.waveform_path_ecg,
    'Logical Reasoning & Problem Solving': CupertinoIcons.flowchart,
    'Analytical Thinking': CupertinoIcons.chart_bar_fill,
    'Decision Making': CupertinoIcons.arrow_branch,
    'Emotional Intelligence': CupertinoIcons.heart_fill,
    'Creativity & Adaptability': CupertinoIcons.lightbulb_fill,
    'Self-Awareness & Growth Mindset': CupertinoIcons.sparkles,
  };

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeInOut);
    _loadQuestions();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // ── Data loading ────────────────────────────────────────────────────────
  Future<void> _loadQuestions() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('cognitive_questions')
          .orderBy('order')
          .get();

      final questions =
          snapshot.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      if (!mounted) return;
      setState(() {
        _questions = questions;
        _loading = false;
      });

      // Questions are admin-managed only; students must not seed them.
      if (questions.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'No cognitive questions are available yet. Please ask an administrator to add them.'),
          ),
        );
      }
      _animController.forward();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  // ── Navigation ──────────────────────────────────────────────────────────
  void _selectAnswer(int score) {
    setState(() => _answers[_currentIndex] = score);
  }

  void _goNext() {
    if (_answers[_currentIndex] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an answer before continuing.'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_currentIndex < _questions.length - 1) {
      _animController.reset();
      setState(() => _currentIndex++);
      _animController.forward();
    } else {
      _submitQuiz();
    }
  }

  void _goPrev() {
    if (_currentIndex > 0) {
      _animController.reset();
      setState(() => _currentIndex--);
      _animController.forward();
    }
  }

  // ── Submit ───────────────────────────────────────────────────────────────
  Future<void> _submitQuiz() async {
    setState(() => _submitting = true);

    try {
      // Calculate domain-wise scores
      final Map<String, int> domainScores = {};
      final Map<String, int> domainMax = {};

      for (int i = 0; i < _questions.length; i++) {
        final domain = _questions[i]['domain'] as String;
        final score = _answers[i] ?? 0;
        domainScores[domain] = (domainScores[domain] ?? 0) + score;
        domainMax[domain] = (domainMax[domain] ?? 0) + 4; // max 4 per question
      }

      final totalScore = domainScores.values.fold(0, (a, b) => a + b);
      final maxScore = _questions.length * 4;

      // Rules allow a result doc only for the identity Firebase Auth verified.
      final user = AuthService.currentUser;
      final email = user?.email?.trim().toLowerCase();
      final verifiedMobile = user?.phoneNumber != null
          ? AuthService.normalizeMobile(user!.phoneNumber!)
          : '';
      final String? resultId = (email != null && email.isNotEmpty)
          ? email
          : (verifiedMobile.isNotEmpty ? verifiedMobile : null);

      if (resultId == null) {
        throw Exception('Please sign in again before saving your result.');
      }

      Map<String, dynamic> studentData =
          await AuthService.getCachedProfile() ?? {};
      if (studentData.isEmpty && email != null) {
        await AuthService.getStudentProfileByEmail(email);
        studentData = await AuthService.getCachedProfile() ?? {};
      } else if (studentData.isEmpty && verifiedMobile.isNotEmpty) {
        await AuthService.getStudentProfile(verifiedMobile);
        studentData = await AuthService.getCachedProfile() ?? {};
      }

      await FirebaseFirestore.instance
          .collection('cognitive_results')
          .doc(resultId)
          .set({
        'mobile': verifiedMobile,
        'name': studentData['name'] ?? '',
        'email': email ?? (studentData['email'] ?? '').toString().toLowerCase(),
        'department': studentData['department'] ?? '',
        'year': studentData['year'] ?? '',
        'totalScore': totalScore,
        'maxScore': maxScore,
        'domainScores': domainScores,
        'domainMax': domainMax,
        'answers': _answers.map((k, v) => MapEntry(k.toString(), v)),
        'totalQuestions': _questions.length,
        'createdAt': FieldValue.serverTimestamp(),
        'date': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CognitiveResultScreen(
            totalScore: totalScore,
            maxScore: maxScore,
            domainScores: domainScores,
            domainMax: domainMax,
            studentName: studentData['name'] ?? 'Student',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyError(e))),
      );
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 16),
              Text(
                'Loading questions…',
                style: TextStyle(color: AppColors.grey, fontSize: 13.5),
              ),
            ],
          ),
        ),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: GlassPanel(
                radius: 26,
                padding:
                    const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const GlassIconBadge(
                      icon: CupertinoIcons.exclamationmark_circle_fill,
                      color: AppColors.orange,
                      size: 60,
                      radius: 20,
                      iconSize: 27,
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'No questions found',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Ask an administrator to add cognitive questions, then try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.grey,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    GlassPrimaryButton(
                      label: 'Try again',
                      height: 46,
                      onPressed: () {
                        setState(() => _loading = true);
                        _loadQuestions();
                      },
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Back'),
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

    final q = _questions[_currentIndex];
    final domain = q['domain'] as String;
    final domainColor = _domainColors[domain] ?? AppColors.primary;
    final domainIcon = _domainIcons[domain] ?? CupertinoIcons.question_circle_fill;
    final options = (q['options'] as List).cast<String>();
    final scores = (q['scores'] as List).cast<int>();
    final totalQ = _questions.length;
    final progress = (_currentIndex + 1) / totalQ;
    final answeredCount = _answers.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────
            _buildHeader(progress, answeredCount, totalQ),

            // ── Question ────────────────────────────────────────────────
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Question card ──
                      GlassPanel(
                        radius: 26,
                        blur: 22,
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GlassPill(
                              label: domain,
                              icon: domainIcon,
                              color: domainColor,
                              dense: true,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '${_currentIndex + 1}. ${q['text']}',
                              style: const TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                                height: 1.45,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      const Text(
                        'Choose the option that fits you best',
                        style: TextStyle(
                          color: AppColors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // ── Options ──
                      ...List.generate(options.length, (i) {
                        final isSelected = _answers[_currentIndex] == scores[i];
                        final label =
                            String.fromCharCode(65 + i); // A, B, C, D
                        return _OptionTile(
                          label: label,
                          text: options[i],
                          isSelected: isSelected,
                          primaryColor: AppColors.primary,
                          onTap: () => _selectAnswer(scores[i]),
                        );
                      }),

                      const SizedBox(height: 10),

                      // ── Tip ──
                      GlassPanel(
                        radius: 18,
                        blur: 16,
                        padding: const EdgeInsets.all(14),
                        tint: const Color(0xFFFEF7E4),
                        borderColor: const Color(0xFFFDE68A),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(CupertinoIcons.lightbulb_fill,
                                color: Color(0xFFD97706), size: 17),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'There are no right or wrong answers. Answer based on your true behaviour.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: const Color(0xFF92400E)
                                      .withValues(alpha: 0.95),
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),

            // ── Bottom navigation ────────────────────────────────────────
            _buildBottomNav(totalQ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(double progress, int answered, int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: GlassPanel(
        radius: 22,
        blur: 20,
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 14),
        child: Column(
          children: [
            Row(
              children: [
                GlassRoundButton(
                  icon: CupertinoIcons.arrow_left,
                  size: 38,
                  onTap: () => Navigator.pop(context),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Cognitive Level Test',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GlassPill(
                  label: '$answered / $total',
                  color: AppColors.primary,
                  dense: true,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: AppColors.primary.withValues(alpha: 0.10),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(int total) {
    final isFirst = _currentIndex == 0;
    final isLast = _currentIndex == total - 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Row(
        children: [
          if (!isFirst) ...[
            Expanded(
              child: GlassSecondaryButton(
                label: 'Previous',
                icon: CupertinoIcons.arrow_left,
                height: 52,
                onPressed: _goPrev,
              ),
            ),
            const SizedBox(width: 11),
          ],
          Expanded(
            flex: 2,
            child: GlassPrimaryButton(
              label: _submitting
                  ? 'Saving…'
                  : isLast
                      ? 'Submit Test'
                      : 'Next',
              icon: isLast
                  ? CupertinoIcons.checkmark_seal_fill
                  : CupertinoIcons.arrow_right,
              height: 52,
              loading: _submitting,
              onPressed: _submitting ? null : _goNext,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Option Tile Widget ───────────────────────────────────────────────────────
class _OptionTile extends StatelessWidget {
  final String label;
  final String text;
  final bool isSelected;
  final Color primaryColor;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.text,
    required this.isSelected,
    required this.primaryColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: 0.10)
              : Colors.white.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? primaryColor.withValues(alpha: 0.75)
                : Colors.white.withValues(alpha: 0.8),
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primaryColor.withValues(alpha: 0.18),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryColor
                    : primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : primaryColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? primaryColor : AppColors.ink,
                  height: 1.35,
                ),
              ),
            ),
            if (isSelected)
              Icon(CupertinoIcons.checkmark_circle_fill,
                  color: primaryColor, size: 20),
          ],
        ),
      ),
    );
  }
}
