import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/presentation/screens/student/booking_screen.dart';
import 'package:unipath/presentation/screens/student/student_home_screen.dart';

class CareerResultScreen extends StatefulWidget {
  final int score;
  final int visualScore;
  final int auditoryScore;
  final int kinestheticScore;
  final String dominantStyle;
  final bool quizJustCompleted;

  const CareerResultScreen({
    super.key,
    required this.score,
    required this.visualScore,
    required this.auditoryScore,
    required this.kinestheticScore,
    required this.dominantStyle,
    this.quizJustCompleted = false,
  });

  @override
  State<CareerResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<CareerResultScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _progressAnim;
  Map<String, dynamic>? _profile;

  String get _label {
    if (widget.score >= 80) return 'Excellent!';
    if (widget.score >= 60) return 'Great!';
    if (widget.score >= 40) return 'Good';
    return 'Keep Going!';
  }

  Color get _labelColor {
    if (widget.score >= 80) return AppColors.green;
    if (widget.score >= 60) return AppColors.primary;
    if (widget.score >= 40) return AppColors.orange;
    return AppColors.red;
  }

  String get _styleDescription {
    switch (widget.dominantStyle) {
      case 'Visual':
        return 'You learn best by seeing. You prefer diagrams, charts, and written instructions.';
      case 'Auditory':
        return 'You learn best by listening. You prefer verbal instructions and discussions.';
      case 'Kinesthetic':
        return 'You learn best by doing. You prefer hands-on activities and practical work.';
      default:
        return 'You are a multi-sensory learner!';
    }
  }

  String get _studyTips {
    switch (widget.dominantStyle) {
      case 'Visual':
        return '• Use color-coded notes and mind maps\n• Watch video tutorials\n• Draw diagrams and flowcharts\n• Use flashcards with images';
      case 'Auditory':
        return '• Record lectures and replay them\n• Read notes aloud\n• Join study groups for discussion\n• Use rhymes and mnemonics';
      case 'Kinesthetic':
        return '• Take frequent breaks while studying\n• Use real-life examples\n• Do practice problems and experiments\n• Write and rewrite key concepts';
      default:
        return '• Combine visual, auditory, and hands-on methods\n• Experiment with different study styles\n• Stay consistent with your schedule';
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _progressAnim = Tween<double>(
      begin: 0,
      end: widget.score / 100,
    ).animate(CurvedAnimation(
        parent: _controller, curve: Curves.easeOut));
    _controller.forward();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await AuthService.getCachedProfile();
    if (mounted) setState(() => _profile = profile);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ── Generate and download PDF ──────────────────────────────
  Future<void> _downloadPDF() async {
    final doc = pw.Document();

    final purple = PdfColor.fromHex('#5B21B6');
    final darkPurple = PdfColor.fromHex('#3B0764');
    final lightPurple = PdfColor.fromHex('#EDE9FE');
    final white = PdfColors.white;
    final grey = PdfColor.fromHex('#6B7280');

    final studentName = _profile?['name'] ?? 'Student';
    final studentDept = _profile?['department'] ?? '';
    final studentYear = _profile?['year'] ?? '';
    final studentMobile = _profile?['mobile'] ?? '';
    final now = DateTime.now();
    final dateStr =
        '${now.day}/${now.month}/${now.year}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(0),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // ── Header ──
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                    horizontal: 40, vertical: 32),
                color: darkPurple,
                child: pw.Column(
                  crossAxisAlignment:
                      pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment:
                          pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Column(
                          crossAxisAlignment:
                              pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'UniPath',
                              style: pw.TextStyle(
                                color: white,
                                fontSize: 28,
                                fontWeight:
                                    pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              'Nehru Arts and Science College',
                              style: pw.TextStyle(
                                color: PdfColor.fromHex(
                                    '#D8B4FE'),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        pw.Container(
                          padding:
                              const pw.EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6),
                          decoration: pw.BoxDecoration(
                            color: purple,
                            borderRadius:
                                pw.BorderRadius.circular(20),
                          ),
                          child: pw.Text(
                            'NASC',
                            style: pw.TextStyle(
                              color: white,
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 16),
                    pw.Divider(
                        color: PdfColor.fromHex('#7C3AED'),
                        thickness: 1),
                    pw.SizedBox(height: 12),
                    pw.Text(
                      'Learning Style Assessment Report',
                      style: pw.TextStyle(
                        color: white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Generated on $dateStr',
                      style: pw.TextStyle(
                        color:
                            PdfColor.fromHex('#D8B4FE'),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Body ──
              pw.Expanded(
                child: pw.Container(
                  color: PdfColors.white,
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 40, vertical: 28),
                  child: pw.Column(
                    crossAxisAlignment:
                        pw.CrossAxisAlignment.stretch,
                    children: [
                      // Student Info
                      pw.Container(
                        padding: const pw.EdgeInsets.all(16),
                        decoration: pw.BoxDecoration(
                          color: lightPurple,
                          borderRadius:
                              pw.BorderRadius.circular(12),
                        ),
                        child: pw.Column(
                          crossAxisAlignment:
                              pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'Student Information',
                              style: pw.TextStyle(
                                color: darkPurple,
                                fontSize: 13,
                                fontWeight:
                                    pw.FontWeight.bold,
                              ),
                            ),
                            pw.SizedBox(height: 10),
                            pw.Row(
                              children: [
                                _pdfInfoItem('Name',
                                    studentName, darkPurple),
                                pw.SizedBox(width: 40),
                                _pdfInfoItem('Department',
                                    studentDept, darkPurple),
                                pw.SizedBox(width: 40),
                                _pdfInfoItem(
                                    'Year',
                                    studentYear,
                                    darkPurple),
                              ],
                            ),
                            pw.SizedBox(height: 8),
                            _pdfInfoItem('Mobile',
                                studentMobile, darkPurple),
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 20),

                      // Score + Style row
                      pw.Row(
                        children: [
                          // Score box
                          pw.Expanded(
                            child: pw.Container(
                              padding:
                                  const pw.EdgeInsets.all(
                                      20),
                              decoration: pw.BoxDecoration(
                                color: purple,
                                borderRadius:
                                    pw.BorderRadius.circular(
                                        12),
                              ),
                              child: pw.Column(
                                children: [
                                  pw.Text(
                                    '${widget.score}%',
                                    style: pw.TextStyle(
                                      color: white,
                                      fontSize: 40,
                                      fontWeight:
                                          pw.FontWeight.bold,
                                    ),
                                  ),
                                  pw.Text(
                                    _label,
                                    style: pw.TextStyle(
                                      color: PdfColor
                                          .fromHex('#D8B4FE'),
                                      fontSize: 14,
                                      fontWeight:
                                          pw.FontWeight.bold,
                                    ),
                                  ),
                                  pw.SizedBox(height: 4),
                                  pw.Text(
                                    'Overall Score',
                                    style: pw.TextStyle(
                                      color: PdfColor
                                          .fromHex('#D8B4FE'),
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          pw.SizedBox(width: 16),

                          // Style box
                          pw.Expanded(
                            child: pw.Container(
                              padding:
                                  const pw.EdgeInsets.all(
                                      20),
                              decoration: pw.BoxDecoration(
                                color: lightPurple,
                                borderRadius:
                                    pw.BorderRadius.circular(
                                        12),
                              ),
                              child: pw.Column(
                                crossAxisAlignment:
                                    pw.CrossAxisAlignment
                                        .start,
                                children: [
                                  pw.Text(
                                    'Learning Style',
                                    style: pw.TextStyle(
                                      color: grey,
                                      fontSize: 10,
                                    ),
                                  ),
                                  pw.SizedBox(height: 6),
                                  pw.Text(
                                    '${widget.dominantStyle} Learner',
                                    style: pw.TextStyle(
                                      color: darkPurple,
                                      fontSize: 18,
                                      fontWeight:
                                          pw.FontWeight.bold,
                                    ),
                                  ),
                                  pw.SizedBox(height: 8),
                                  pw.Text(
                                    _styleDescription,
                                    style: pw.TextStyle(
                                      color: grey,
                                      fontSize: 10,
                                      lineSpacing: 3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 20),

                      // Score breakdown
                      pw.Text(
                        'Score Breakdown',
                        style: pw.TextStyle(
                          color: darkPurple,
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      _pdfScoreBar('Visual',
                          widget.visualScore, purple),
                      pw.SizedBox(height: 8),
                      _pdfScoreBar(
                          'Auditory',
                          widget.auditoryScore,
                          PdfColor.fromHex('#2563EB')),
                      pw.SizedBox(height: 8),
                      _pdfScoreBar(
                          'Kinesthetic',
                          widget.kinestheticScore,
                          PdfColor.fromHex('#16A34A')),
                      pw.SizedBox(height: 20),

                      // Study tips
                      pw.Container(
                        padding: const pw.EdgeInsets.all(16),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                              color: purple, width: 1.5),
                          borderRadius:
                              pw.BorderRadius.circular(12),
                        ),
                        child: pw.Column(
                          crossAxisAlignment:
                              pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              'Study Tips for ${widget.dominantStyle} Learners',
                              style: pw.TextStyle(
                                color: purple,
                                fontSize: 13,
                                fontWeight:
                                    pw.FontWeight.bold,
                              ),
                            ),
                            pw.SizedBox(height: 8),
                            pw.Text(
                              _studyTips,
                              style: pw.TextStyle(
                                color: grey,
                                fontSize: 11,
                                lineSpacing: 4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Footer ──
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                    horizontal: 40, vertical: 16),
                color: lightPurple,
                child: pw.Row(
                  mainAxisAlignment:
                      pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'UniPath — NASC Counselling & Wellness Platform',
                      style: pw.TextStyle(
                          color: grey, fontSize: 9),
                    ),
                    pw.Text(
                      'unipath-nasc.web.app',
                      style: pw.TextStyle(
                          color: purple, fontSize: 9),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'UniPath_Result_$studentName.pdf',
    );
  }

  pw.Widget _pdfInfoItem(
      String label, String value, PdfColor color) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label,
            style: pw.TextStyle(
                color: PdfColor.fromHex('#6B7280'),
                fontSize: 9)),
        pw.SizedBox(height: 2),
        pw.Text(value,
            style: pw.TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  pw.Widget _pdfScoreBar(
      String label, int score, PdfColor color) {
    return pw.Row(
      children: [
        pw.SizedBox(
          width: 80,
          child: pw.Text(label,
              style: pw.TextStyle(
                  color: PdfColor.fromHex('#3B0764'),
                  fontSize: 11)),
        ),
        pw.Expanded(
          child: pw.Container(
            height: 10,
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: score.clamp(0, 30),
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      color: color,
                      borderRadius: pw.BorderRadius.horizontal(
                        left: pw.Radius.circular(5),
                      ),
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: (30 - score).clamp(0, 30),
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromHex('#EDE9FE'),
                      borderRadius: pw.BorderRadius.horizontal(
                        right: pw.Radius.circular(5),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Text('$score/30',
            style: pw.TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: pw.FontWeight.bold)),
      ],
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
          'Your Result',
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
            // ── Score card ──
            GlassPanel(
              radius: 30,
              blur: 26,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _progressAnim,
                    builder: (context, child) {
                      return SizedBox(
                        width: 170,
                        height: 170,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 170,
                              height: 170,
                              child: CircularProgressIndicator(
                                value: 1.0,
                                strokeWidth: 14,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.primary.withValues(alpha: 0.12),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 170,
                              height: 170,
                              child: CircularProgressIndicator(
                                value: _progressAnim.value,
                                strokeWidth: 14,
                                strokeCap: StrokeCap.round,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                            Text(
                              '${(widget.score * _progressAnim.value).round()}%',
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.2,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _label,
                    style: TextStyle(
                      color: _labelColor,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GlassPill(
                    label: '${widget.dominantStyle} Learner',
                    icon: CupertinoIcons.lightbulb_fill,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── Score breakdown ──
            GlassPanel(
              radius: 24,
              blur: 20,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(CupertinoIcons.chart_bar_fill,
                          size: 15, color: AppColors.primary),
                      SizedBox(width: 7),
                      Text(
                        'Score Breakdown',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  _buildScoreBar(
                      'Visual', widget.visualScore, AppColors.primary),
                  const SizedBox(height: 11),
                  _buildScoreBar(
                      'Auditory', widget.auditoryScore, AppColors.blue),
                  const SizedBox(height: 11),
                  _buildScoreBar('Kinesthetic', widget.kinestheticScore,
                      AppColors.green),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── Counselling suggestion ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF6D28D9), AppColors.primary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.30),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.white.withValues(alpha: 0.20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(CupertinoIcons.lightbulb_fill,
                            color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 11),
                      const Text(
                        'Counselling Suggestion',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Text(
                    _styleDescription,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.95),
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.white.withValues(alpha: 0.14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(CupertinoIcons.person_2_fill,
                            color: Colors.white.withValues(alpha: 0.9),
                            size: 15),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'You are recommended to book a counselling session with our expert.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 12,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // ── Download PDF ──
            GestureDetector(
              onTap: _downloadPDF,
              child: Container(
                height: 56,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF22C55E), Color(0xFF15803D)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF16A34A).withValues(alpha: 0.32),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(CupertinoIcons.arrow_down_to_line,
                        color: Colors.white, size: 18),
                    SizedBox(width: 9),
                    Text(
                      'Download Result PDF',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Book session ──
            GlassPrimaryButton(
              label: 'Book Session',
              icon: CupertinoIcons.calendar,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BookingScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),

            TextButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StudentHomeScreen(
                      quizJustCompleted: widget.quizJustCompleted,
                    ),
                  ),
                  (route) => false,
                );
              },
              child: const Text(
                'Go to Dashboard',
                style: TextStyle(
                  color: AppColors.grey,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreBar(String label, int score, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: score / 30,
              backgroundColor: color.withValues(alpha: 0.13),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 9,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: color.withValues(alpha: 0.12),
          ),
          child: Text(
            '$score/30',
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
