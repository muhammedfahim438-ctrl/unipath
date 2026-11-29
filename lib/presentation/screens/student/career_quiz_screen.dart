import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/presentation/screens/student/career_result_screen.dart';

// ── Section 1 — Visual ────────────────────────────────────────
const List<String> _section1 = [
  'I enjoy doodling and even my notes have lots of pictures and arrows in them.',
  'I remember something better if I write it down.',
  'I get lost or am late if someone tells me how to get somewhere and I don\'t write down directions.',
  'When trying to remember something new, it helps me to get a picture of it in my mind.',
  'If I am taking a test, I can see the textbook page and where the answer is located.',
  'It helps me to look at the person while listening; it keeps me focused.',
  'Using flashcards helps me to retain material for tests.',
  'It\'s hard for me to understand what a person is saying when there are people talking or music playing.',
  'It\'s hard for me to understand a joke when someone tells me.',
  'It is better for me to get work done in a quiet place.',
];

// ── Section 2 — Auditory ──────────────────────────────────────
const List<String> _section2 = [
  'My written work doesn\'t look neat. My papers have crossed-out words and erasures.',
  'It helps to use my finger as a pointer when reading to keep my place.',
  'Papers with very small print or poor copies are tough on me.',
  'I understand how to do something if someone tells me, rather than having to read it.',
  'I remember things that I hear, rather than things that I see or read.',
  'Writing is tiring. I press down too hard with my pen or pencil.',
  'My eyes get tired fast, even though the eye doctor says my eyes are ok.',
  'When I read, I mix up words that look alike, such as "them" and "then".',
  'It\'s hard for me to read other people\'s handwriting.',
  'If I had the choice, I would choose to hear new information rather than read it.',
];

// ── Section 3 — Kinesthetic ───────────────────────────────────
const List<String> _section3 = [
  'I don\'t like to read directions; I\'d rather just start doing.',
  'I learn best when I am shown how to do something and have the opportunity to do it.',
  'Studying at a desk is not for me.',
  'I tend to solve problems through trial-and-error rather than step-by-step.',
  'Before I follow directions, it helps me to see someone else do it first.',
  'I find myself needing frequent breaks while studying.',
  'I am not skilled in giving verbal explanations or directions.',
  'I do not become easily lost, even in strange surroundings.',
  'I think better when I have the freedom to move around.',
  'When I can\'t think of a specific word, I\'ll use my hands a lot.',
];

class CareerQuizScreen extends StatefulWidget {
  const CareerQuizScreen({super.key});

  @override
  State<CareerQuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<CareerQuizScreen> {
  int _currentSection = 0; // 0=Visual, 1=Auditory, 2=Kinesthetic
  int _currentQuestion = 0;
  int? _selectedScore;
  int _timeLeft = 30 * 60;
  Timer? _timer;
  bool _isSaving = false;

  // Scores for each section
  final List<List<int?>> _answers = [
    List.filled(10, null),
    List.filled(10, null),
    List.filled(10, null),
  ];

  final List<String> _sectionNames = [
    'Section 1 — Visual',
    'Section 2 — Auditory',
    'Section 3 — Kinesthetic',
  ];

  final List<List<String>> _allQuestions = [
    _section1,
    _section2,
    _section3,
  ];

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(
        const Duration(seconds: 1), (timer) {
      if (_timeLeft == 0) {
        timer.cancel();
        _submitQuiz();
      } else {
        if (mounted) setState(() => _timeLeft--);
      }
    });
  }

  String get _timeDisplay {
    final m = (_timeLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_timeLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  int get _totalQuestions => 30;
  int get _answeredSoFar =>
      (_currentSection * 10) + _currentQuestion;

  void _nextQuestion() {
    if (_selectedScore == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select Never, Sometimes or Often')),
      );
      return;
    }

    // Save answer
    _answers[_currentSection][_currentQuestion] = _selectedScore;

    if (_currentQuestion < 9) {
      // Next question in same section
      setState(() {
        _currentQuestion++;
        _selectedScore = _answers[_currentSection][_currentQuestion];
      });
    } else if (_currentSection < 2) {
      // Move to next section
      setState(() {
        _currentSection++;
        _currentQuestion = 0;
        _selectedScore = _answers[_currentSection][_currentQuestion];
      });
    } else {
      // All done!
      _submitQuiz();
    }
  }

  void _previousQuestion() {
    if (_currentQuestion > 0) {
      setState(() {
        _currentQuestion--;
        _selectedScore = _answers[_currentSection][_currentQuestion];
      });
    } else if (_currentSection > 0) {
      setState(() {
        _currentSection--;
        _currentQuestion = 9;
        _selectedScore = _answers[_currentSection][_currentQuestion];
      });
    }
  }

  Future<void> _submitQuiz() async {
    _timer?.cancel();
    setState(() => _isSaving = true);

    // Calculate section totals
    int visualScore = _answers[0]
        .map((a) => a ?? 1)
        .reduce((a, b) => a + b);
    int auditoryScore = _answers[1]
        .map((a) => a ?? 1)
        .reduce((a, b) => a + b);
    int kinestheticScore = _answers[2]
        .map((a) => a ?? 1)
        .reduce((a, b) => a + b);

    // Dominant style
    String dominantStyle = 'Visual';
    int maxScore = visualScore;
    if (auditoryScore > maxScore) {
      dominantStyle = 'Auditory';
      maxScore = auditoryScore;
    }
    if (kinestheticScore > maxScore) {
      dominantStyle = 'Kinesthetic';
    }

    // Score as percentage of max (30)
    final totalScore = visualScore + auditoryScore + kinestheticScore;
    final scorePercent = ((maxScore / 30) * 100).round();

    try {
      final user = AuthService.currentUser;
      final cached = await AuthService.getCachedProfile();
      final name = cached?['name'] ?? 'Student';
      final department = cached?['department'] ?? '';
      final year = cached?['year'] ?? '';

      // Firestore rules permit exactly one result doc per verified identity.
      // Email users own <lowercase-email>; phone users own <normalized-mobile>.
      final email = user?.email?.trim().toLowerCase();
      final verifiedMobile = user?.phoneNumber != null
          ? AuthService.normalizeMobile(user!.phoneNumber!)
          : '';
      final profileMobile = AuthService.normalizeMobile(
          user?.phoneNumber ?? cached?['mobile'] ?? '');
      final String? resultId = (email != null && email.isNotEmpty)
          ? email
          : (verifiedMobile.isNotEmpty ? verifiedMobile : null);

      if (resultId != null) {
        final resultData = {
          'name': name,
          'department': department,
          'year': year,
          'mobile': email != null ? profileMobile : verifiedMobile,
          'email': email ?? (cached?['email'] ?? '').toString().toLowerCase(),
          'visual_score': visualScore,
          'auditory_score': auditoryScore,
          'kinesthetic_score': kinestheticScore,
          'dominant_style': dominantStyle,
          'total_score': totalScore,
          'score_percent': scorePercent,
          'date': DateTime.now().toIso8601String(),
          'createdAt': FieldValue.serverTimestamp(),
        };

        await FirebaseFirestore.instance
            .collection('learning_style_results')
            .doc(resultId)
            .set(resultData);
      }
    } catch (e) {
      // Continue even if save fails; the result screen still shows the score.
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CareerResultScreen(
          score: scorePercent,
          visualScore: _answers[0]
              .map((a) => a ?? 1)
              .reduce((a, b) => a + b),
          auditoryScore: _answers[1]
              .map((a) => a ?? 1)
              .reduce((a, b) => a + b),
          kinestheticScore: _answers[2]
              .map((a) => a ?? 1)
              .reduce((a, b) => a + b),
          dominantStyle: dominantStyle,
          // Tell dashboard not to show the quiz popup again this session
          quizJustCompleted: true,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentQ = _allQuestions[_currentSection][_currentQuestion];
    final overallQuestion = _answeredSoFar + 1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  GlassRoundButton(
                    icon: CupertinoIcons.arrow_left,
                    size: 38,
                    onTap: _previousQuestion,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _sectionNames[_currentSection],
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Question $overallQuestion of $_totalQuestions',
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 13, vertical: 9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primary.withValues(alpha: 0.16),
                          AppColors.primary.withValues(alpha: 0.06),
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.time,
                            size: 14, color: AppColors.primary),
                        const SizedBox(width: 5),
                        Text(
                          _timeDisplay,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Question ──
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Progress ──
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: overallQuestion / _totalQuestions,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.10),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                        minHeight: 7,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Question card ──
                    GlassPanel(
                      radius: 26,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GlassPill(
                            label: 'Q.$overallQuestion',
                            dense: true,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            currentQ,
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                              letterSpacing: -0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // ── Score options ──
                    const Text(
                      'How often does this apply to you?',
                      style: TextStyle(
                        color: AppColors.grey,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 13),

                    _buildScoreOption(
                      score: 1,
                      label: 'Never',
                      subtitle: 'Never applies to me',
                      icon: CupertinoIcons.xmark,
                      color: AppColors.red,
                    ),
                    const SizedBox(height: 10),

                    _buildScoreOption(
                      score: 2,
                      label: 'Sometimes',
                      subtitle: 'Sometimes applies to me',
                      icon: CupertinoIcons.minus,
                      color: AppColors.orange,
                    ),
                    const SizedBox(height: 10),

                    _buildScoreOption(
                      score: 3,
                      label: 'Often',
                      subtitle: 'Often applies to me',
                      icon: CupertinoIcons.checkmark,
                      color: AppColors.green,
                    ),
                  ],
                ),
              ),
            ),

            // ── Footer ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: Row(
                children: [
                  Text(
                    '$overallQuestion / $_totalQuestions',
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 148,
                    child: GlassPrimaryButton(
                      label: _currentSection == 2 && _currentQuestion == 9
                          ? 'Submit'
                          : 'Next',
                      icon: _currentSection == 2 && _currentQuestion == 9
                          ? CupertinoIcons.checkmark_seal_fill
                          : CupertinoIcons.arrow_right,
                      height: 50,
                      loading: _isSaving,
                      onPressed: _isSaving ? null : _nextQuestion,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreOption({
    required int score,
    required String label,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedScore == score;
    return GestureDetector(
      onTap: () => setState(() => _selectedScore = score),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: isSelected
              ? color.withValues(alpha: 0.10)
              : Colors.white.withValues(alpha: 0.55),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.75)
                : Colors.white.withValues(alpha: 0.8),
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.20),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                color: isSelected ? color : color.withValues(alpha: 0.14),
              ),
              child: Icon(icon,
                  color: isSelected ? Colors.white : color, size: 20),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: isSelected ? color : AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(CupertinoIcons.checkmark_circle_fill,
                  color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
