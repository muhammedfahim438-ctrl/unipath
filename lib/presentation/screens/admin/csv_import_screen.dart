import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/data/services/csv_export_service.dart';

class CsvImportScreen extends StatefulWidget {
  const CsvImportScreen({super.key});

  @override
  State<CsvImportScreen> createState() => _AdminCsvScreenState();
}

class _AdminCsvScreenState extends State<CsvImportScreen> {
  bool _isLoading = true;
  bool _isGenerating = false;
  Map<String, dynamic> _stats = {
    'total': 0,
    'visual': 0,
    'auditory': 0,
    'kinesthetic': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final stats = await CsvExportService.getReportStats();
    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
  }

  Future<void> _generateCSV() async {
    setState(() => _isGenerating = true);
    try {
      await CsvExportService.generateAndShareCSV();
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isGenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e)),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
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
          'Learning Style Report',
          style: TextStyle(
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
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header card ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF6D28D9),
                          AppColors.primary,
                          Color(0xFF4C1D95),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.32),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(17),
                            color: Colors.white.withValues(alpha: 0.18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            CupertinoIcons.chart_bar_fill,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Learning Style Quiz Results',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${_stats['total']} students have completed the quiz',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Stats ──
                  const GlassSectionTitle(
                    title: 'Learning Style Distribution',
                    subtitle: 'Across all completed quizzes',
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          title: 'Visual',
                          value: '${_stats['visual']}',
                          icon: CupertinoIcons.eye_fill,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: _StatCard(
                          title: 'Auditory',
                          value: '${_stats['auditory']}',
                          icon: CupertinoIcons.speaker_2_fill,
                          color: AppColors.blue,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: _StatCard(
                          title: 'Kinesthetic',
                          value: '${_stats['kinesthetic']}',
                          icon: CupertinoIcons.hand_draw_fill,
                          color: AppColors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  // ── CSV info ──
                  GlassPanel(
                    radius: 24,
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'CSV Report Contains',
                          style: TextStyle(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                        SizedBox(height: 14),
                        _InfoRow(
                            icon: CupertinoIcons.person_fill,
                            text: 'Student Name'),
                        _InfoRow(
                            icon: CupertinoIcons.building_2_fill,
                            text: 'Department'),
                        _InfoRow(
                            icon: CupertinoIcons.calendar,
                            text: 'Year'),
                        _InfoRow(
                            icon: CupertinoIcons.eye_fill,
                            text: 'Visual Score'),
                        _InfoRow(
                            icon: CupertinoIcons.speaker_2_fill,
                            text: 'Auditory Score'),
                        _InfoRow(
                            icon: CupertinoIcons.hand_draw_fill,
                            text: 'Kinesthetic Score'),
                        _InfoRow(
                            icon: CupertinoIcons.star_fill,
                            text: 'Dominant Style'),
                        _InfoRow(
                            icon: CupertinoIcons.percent,
                            text: 'Score Percentage'),
                        _InfoRow(
                            icon: CupertinoIcons.time,
                            text: 'Date Completed'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  GlassPrimaryButton(
                    label: _isGenerating
                        ? 'Generating…'
                        : 'Generate & Share CSV',
                    icon: CupertinoIcons.arrow_down_to_line,
                    loading: _isGenerating,
                    onPressed: _stats['total'] == 0 || _isGenerating
                        ? null
                        : _generateCSV,
                  ),
                  if (_stats['total'] == 0) ...[
                    const SizedBox(height: 10),
                    const Center(
                      child: Text(
                        'No quiz results yet. Students need to complete the quiz first.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.grey, fontSize: 11.5),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 20,
      blur: 18,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(
        children: [
          GlassIconBadge(
            icon: icon,
            color: color,
            size: 40,
            radius: 13,
            iconSize: 20,
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            title,
            style: const TextStyle(fontSize: 10.5, color: AppColors.grey),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 10),
          Text(
            text,
            style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
