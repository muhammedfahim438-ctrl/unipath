import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/student/student_home_screen.dart';

// ─────────────────────────────────────────
//  Cognitive Result Screen
// ─────────────────────────────────────────

class CognitiveResultScreen extends StatelessWidget {
  final int totalScore;
  final int maxScore;
  final Map<String, int> domainScores;
  final Map<String, int> domainMax;
  final String studentName;

  const CognitiveResultScreen({
    super.key,
    required this.totalScore,
    required this.maxScore,
    required this.domainScores,
    required this.domainMax,
    required this.studentName,
  });

  // ── Level config ──────────────────────────────────────────────────────────
  _LevelConfig get _levelConfig {
    if (totalScore >= 65) {
      return const _LevelConfig(
        label: 'Advanced Cognitive Level',
        icon: CupertinoIcons.checkmark_seal_fill,
        color: Color(0xFF059669),
        lightColor: Color(0xFFD1FAE5),
        description:
            'Excellent analytical thinking, strong decision-making and high learning capacity.',
        advice:
            'Your cognitive profile is exceptional! Consider leadership roles, advanced skill development and research-oriented activities.',
        strengths: [
          'Analytical Thinking',
          'Decision Making',
          'Logical Reasoning & Problem Solving'
        ],
        barColor: Color(0xFF059669),
      );
    } else if (totalScore >= 50) {
      return const _LevelConfig(
        label: 'Strong Cognitive Level',
        icon: CupertinoIcons.sparkles,
        color: Color(0xFF2563EB),
        lightColor: Color(0xFFDBEAFE),
        description:
            'Good problem solving, balanced emotional control and solid learning ability.',
        advice:
            'You have good cognitive abilities! Focus on career planning, skill enhancement and personal development to reach the advanced level.',
        strengths: [
          'Memory & Learning',
          'Emotional Intelligence',
          'Creativity & Adaptability'
        ],
        barColor: Color(0xFF2563EB),
      );
    } else if (totalScore >= 35) {
      return const _LevelConfig(
        label: 'Developing Cognitive Level',
        icon: CupertinoIcons.chart_bar_fill,
        color: Color(0xFFD97706),
        lightColor: Color(0xFFFEF3C7),
        description:
            'Average reasoning ability with room for improvement in focus and confidence.',
        advice:
            'Try memory exercises, concentration activities and time management training to strengthen your cognitive skills.',
        strengths: [
          'Self-Awareness & Growth Mindset',
          'Creativity & Adaptability'
        ],
        barColor: Color(0xFFD97706),
      );
    } else {
      return const _LevelConfig(
        label: 'Support Required',
        icon: CupertinoIcons.person_2_fill,
        color: Color(0xFFDC2626),
        lightColor: Color(0xFFFEE2E2),
        description:
            'Difficulty handling stress with lower decision confidence at this time.',
        advice:
            'We recommend booking a counselling session. Stress management activities and a personalized learning plan can help you grow.',
        strengths: ['Self-Awareness & Growth Mindset'],
        barColor: Color(0xFFDC2626),
      );
    }
  }

  // ── Domain display config ─────────────────────────────────────────────────
  static const Map<String, _DomainMeta> _domainMeta = {
    'Attention & Concentration': _DomainMeta(
        icon: CupertinoIcons.scope, color: Color(0xFF7C3AED)),
    'Memory & Learning': _DomainMeta(
        icon: CupertinoIcons.waveform_path_ecg, color: Color(0xFF2563EB)),
    'Logical Reasoning & Problem Solving': _DomainMeta(
        icon: CupertinoIcons.flowchart, color: Color(0xFF059669)),
    'Analytical Thinking': _DomainMeta(
        icon: CupertinoIcons.chart_bar_fill, color: Color(0xFFD97706)),
    'Decision Making': _DomainMeta(
        icon: CupertinoIcons.arrow_branch, color: Color(0xFFDC2626)),
    'Emotional Intelligence': _DomainMeta(
        icon: CupertinoIcons.heart_fill, color: Color(0xFFDB2777)),
    'Creativity & Adaptability': _DomainMeta(
        icon: CupertinoIcons.lightbulb_fill, color: Color(0xFF0891B2)),
    'Self-Awareness & Growth Mindset': _DomainMeta(
        icon: CupertinoIcons.sparkles, color: Color(0xFF65A30D)),
  };

  void _goHome(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const StudentHomeScreen(quizJustCompleted: true),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final level = _levelConfig;
    final safeMax = maxScore > 0 ? maxScore : 1;
    final percent = (totalScore / safeMax * 100).clamp(0, 100).round();

    return GlassScaffold(
      backgroundColor: Colors.transparent,
      statusBarStyle: GlassStatusBarStyle.dark,
      appBar: GlassAppBar(
        centerTitle: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: GlassRoundButton(
            icon: CupertinoIcons.house_fill,
            size: 38,
            onTap: () => _goHome(context),
          ),
        ),
        title: const Text(
          'Your Results',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
        child: Column(
          children: [
            const SizedBox(height: 6),

            // ── Trophy + Score ───────────────────────────────────
            _buildScoreHero(level, percent),

            const SizedBox(height: 18),

            // ── Score range bar ──────────────────────────────────
            _buildScoreRangeBar(),

            const SizedBox(height: 18),

            // ── Advice card ──────────────────────────────────────
            _buildAdviceCard(level),

            const SizedBox(height: 18),

            // ── Domain breakdown ─────────────────────────────────
            _buildDomainBreakdown(),

            const SizedBox(height: 24),

            // ── Back to dashboard button ──────────────────────────
            GlassPrimaryButton(
              label: 'Back to Dashboard',
              icon: CupertinoIcons.house_fill,
              onPressed: () => _goHome(context),
            ),
          ],
        ),
      ),
    );
  }

  // ── Score hero ────────────────────────────────────────────────────────────
  Widget _buildScoreHero(_LevelConfig level, int percent) {
    final safeMax = maxScore > 0 ? maxScore : 1;
    return GlassPanel(
      radius: 30,
      blur: 26,
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
      child: Column(
        children: [
          // Level badge
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  level.color.withValues(alpha: 0.22),
                  level.color.withValues(alpha: 0.08),
                ],
              ),
              border: Border.all(
                color: level.color.withValues(alpha: 0.28),
                width: 1.4,
              ),
            ),
            child: Icon(level.icon, color: level.color, size: 38),
          ),

          const SizedBox(height: 16),

          // Level label
          Text(
            level.label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: level.color,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Hello, $studentName!',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 18),

          // Score ring
          SizedBox(
            width: 132,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 132,
                  height: 132,
                  child: CircularProgressIndicator(
                    value: (totalScore / safeMax).clamp(0.0, 1.0).toDouble(),
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    backgroundColor: level.color.withValues(alpha: 0.13),
                    valueColor: AlwaysStoppedAnimation<Color>(level.color),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$totalScore',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: level.color,
                        height: 1,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '/ $safeMax',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: level.color.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          GlassPill(
            label: '$percent% Score',
            icon: CupertinoIcons.percent,
            color: level.color,
          ),
        ],
      ),
    );
  }

  // ── Score range bar ───────────────────────────────────────────────────────
  Widget _buildScoreRangeBar() {
    final ranges = [
      _RangeItem('Below 35', 'Support\nRequired', const Color(0xFFDC2626),
          const Color(0xFFFEE2E2), totalScore < 35),
      _RangeItem('35 – 49', 'Developing\nLevel', const Color(0xFFD97706),
          const Color(0xFFFEF3C7), totalScore >= 35 && totalScore < 50),
      _RangeItem('50 – 64', 'Strong\nLevel', const Color(0xFF2563EB),
          const Color(0xFFDBEAFE), totalScore >= 50 && totalScore < 65),
      _RangeItem('65 – 80', 'Advanced\nLevel', const Color(0xFF059669),
          const Color(0xFFD1FAE5), totalScore >= 65),
    ];

    return GlassPanel(
      radius: 22,
      blur: 20,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: ranges.map((r) {
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              decoration: BoxDecoration(
                color: r.isActive
                    ? r.lightColor
                    : Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: r.isActive
                      ? r.color.withValues(alpha: 0.55)
                      : Colors.white.withValues(alpha: 0.7),
                  width: r.isActive ? 1.6 : 1.2,
                ),
              ),
              child: Column(
                children: [
                  if (r.isActive)
                    Container(
                      width: 7,
                      height: 7,
                      decoration:
                          BoxDecoration(color: r.color, shape: BoxShape.circle),
                    ),
                  if (r.isActive) const SizedBox(height: 4),
                  Text(
                    r.scoreRange,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: r.isActive ? r.color : AppColors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    r.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight:
                          r.isActive ? FontWeight.w700 : FontWeight.w400,
                      color: r.isActive
                          ? r.color.withValues(alpha: 0.85)
                          : AppColors.grey.withValues(alpha: 0.8),
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Advice card ───────────────────────────────────────────────────────────
  Widget _buildAdviceCard(_LevelConfig level) {
    return GlassPanel(
      radius: 24,
      blur: 20,
      padding: const EdgeInsets.all(18),
      tint: level.lightColor,
      borderColor: level.color.withValues(alpha: 0.25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlassIconBadge(
                icon: CupertinoIcons.lightbulb_fill,
                color: level.color,
                size: 36,
                radius: 12,
                iconSize: 18,
              ),
              const SizedBox(width: 11),
              Text(
                'Your Cognitive Profile',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: level.color,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            level.description,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.ink,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: level.color.withValues(alpha: 0.16),
              ),
            ),
            child: Text(
              level.advice,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.primaryDark.withValues(alpha: 0.85),
                height: 1.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Domain breakdown ──────────────────────────────────────────────────────
  Widget _buildDomainBreakdown() {
    return GlassPanel(
      radius: 24,
      blur: 20,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(CupertinoIcons.chart_bar_fill,
                  size: 15, color: AppColors.primary),
              SizedBox(width: 7),
              Text(
                'Domain Breakdown',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Performance across all 8 cognitive areas',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.grey,
            ),
          ),
          const SizedBox(height: 18),
          ...domainScores.entries.map((entry) {
            final domain = entry.key;
            final score = entry.value;
            final max = domainMax[domain] ?? 1;
            final meta = _domainMeta[domain] ??
                const _DomainMeta(
                    icon: CupertinoIcons.circle, color: AppColors.primary);
            final pct = max == 0 ? 0.0 : score / max;

            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: meta.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: meta.color.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Icon(meta.icon, color: meta.color, size: 15),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          domain,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      Text(
                        '$score / $max',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: meta.color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 7,
                      backgroundColor: meta.color.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(meta.color),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Helper classes ────────────────────────────────────────────────────────────

class _LevelConfig {
  final String label;
  final IconData icon;
  final Color color;
  final Color lightColor;
  final Color barColor;
  final String description;
  final String advice;
  final List<String> strengths;

  const _LevelConfig({
    required this.label,
    required this.icon,
    required this.color,
    required this.lightColor,
    required this.barColor,
    required this.description,
    required this.advice,
    required this.strengths,
  });
}

class _DomainMeta {
  final IconData icon;
  final Color color;
  const _DomainMeta({required this.icon, required this.color});
}

class _RangeItem {
  final String scoreRange;
  final String label;
  final Color color;
  final Color lightColor;
  final bool isActive;

  const _RangeItem(
      this.scoreRange, this.label, this.color, this.lightColor, this.isActive);
}
