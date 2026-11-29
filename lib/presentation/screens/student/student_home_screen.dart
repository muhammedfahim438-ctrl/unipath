import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:unipath/presentation/screens/student/career_quiz_screen.dart';
import 'package:unipath/presentation/screens/student/cognitive_quiz_screen.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart'
    hide GlassTabBar, GlassTab;
import 'package:unipath/presentation/screens/student/booking_screen.dart';
import 'package:unipath/presentation/screens/student/my_appointments_screen.dart';
import 'package:unipath/presentation/screens/student/ai_chat_screen.dart';
import 'package:unipath/presentation/screens/student/student_profile_screen.dart';
import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/presentation/screens/auth/welcome_screen.dart';
import 'package:unipath/data/services/quotes_service.dart';
import 'package:unipath/presentation/screens/student/thoughts_feedback_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────
//  Screen 7 — Student Dashboard
//  Save to: lib/screens/dashboard_screen.dart
// ─────────────────────────────────────────

class StudentHomeScreen extends StatefulWidget {
  /// Pass quizJustCompleted: true when navigating here right after
  /// the student finishes the quiz — skips the Firestore check entirely.
  final bool quizJustCompleted;
  const StudentHomeScreen({super.key, this.quizJustCompleted = false});

  @override
  State<StudentHomeScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<StudentHomeScreen> {
  int _selectedIndex = 0;
  String _studentName = '';
  Map<String, dynamic>? _nextAppointment; // ← holds nearest upcoming appointment

  @override
  void initState() {
    super.initState();
    _loadStudentName();
    _loadNextAppointment(); // ← load nearest upcoming appointment
    _checkQuizCompletion();
  }

  // ─── Load the nearest upcoming appointment for the banner ──
  Future<void> _loadNextAppointment() async {
    try {
      final user = AuthService.currentUser;
      final email = user?.email?.toLowerCase();
      final mobile = user?.phoneNumber != null
          ? AuthService.normalizeMobile(user!.phoneNumber!)
          : '';
      if (email == null && mobile.isEmpty) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('appointments')
          .where(email != null ? 'email' : 'mobile',
              isEqualTo: email ?? mobile)
          .where('status', whereIn: ['pending', 'confirmed'])
          .get();

      if (snapshot.docs.isEmpty) return;

      // Pick the appointment whose date is closest to today
      Map<String, dynamic>? nearest;
      DateTime? nearestDate;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;

        // date field is stored as "DD MMM" e.g. "9 JUNE" or "20 May"
        final dateStr = (data['date'] as String? ?? '').trim();
        final parts = dateStr.split(' ');
        if (parts.length < 2) continue;

        try {
          final day = int.parse(parts[0]);
          final monthStr = parts[1];
          const months = {
            'JAN': 1, 'FEB': 2, 'MAR': 3, 'APR': 4,
            'MAY': 5, 'JUN': 6, 'JUNE': 6, 'JUL': 7,
            'AUG': 8, 'SEP': 9, 'OCT': 10, 'NOV': 11, 'DEC': 12,
          };
          final month = months[monthStr.toUpperCase()];
          if (month == null) continue;

          final now = DateTime.now();
          var apptDate = DateTime(now.year, month, day);
          // If the date has already passed this year, try next year
          if (apptDate.isBefore(DateTime(now.year, now.month, now.day))) {
            apptDate = DateTime(now.year + 1, month, day);
          }

          if (nearestDate == null || apptDate.isBefore(nearestDate)) {
            nearestDate = apptDate;
            nearest = data;
          }
        } catch (_) {
          continue;
        }
      }

      if (nearest != null && mounted) {
        setState(() => _nextAppointment = nearest);
      }
    } catch (_) {
      // Silently fail — banner just stays hidden
    }
  }

  Future<void> _checkQuizCompletion() async {
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;

    // If the student JUST finished the quiz this session, skip the
    // Firestore check entirely — we know it's done. Show quote directly.
    if (widget.quizJustCompleted) {
      _showDailyQuote();
      return;
    }

    // Get current user identity — do NOT clear cache here
    final user = AuthService.currentUser;
    final cached = await AuthService.getCachedProfile();

    if (cached == null && user == null) return;

    // Result doc IDs match the verified identity used by the quiz writers.
    final emailId = (user?.email ?? cached?['email'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final mobileId = AuthService.normalizeMobile(
        user?.phoneNumber ?? cached?['mobile'] ?? '');

    bool quizDone = false;

    try {
      // Check by email identifier
      if (emailId.isNotEmpty) {
        final docByEmail = await FirebaseFirestore.instance
            .collection('learning_style_results')
            .doc(emailId)
            .get();
        if (docByEmail.exists) quizDone = true;
      }

      // Check by mobile identifier
      if (!quizDone && mobileId.isNotEmpty) {
        final docByMobile = await FirebaseFirestore.instance
            .collection('learning_style_results')
            .doc(mobileId)
            .get();
        if (docByMobile.exists) quizDone = true;
      }
    } catch (e) {
      // On error, assume quiz not done to be safe
      quizDone = false;
    }

    if (!mounted) return;

    if (quizDone) {
      // Quiz already completed — show the daily quote normally
      _showDailyQuote();
    } else {
      // FIX #3: Quiz is MANDATORY — no "Later" button, barrierDismissible: false
      _showMandatoryQuizDialog();
    }
  }

  void _showMandatoryQuizDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Cannot dismiss by tapping outside
      builder: (dialogContext) => PopScope(
        canPop: false, // Cannot dismiss with back button
        child: AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(35),
                ),
                child: const Icon(CupertinoIcons.question_circle_fill,
                    color: AppColors.primary, size: 36),
              ),
              const SizedBox(height: 16),
              const Text('Learning Style Quiz',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark)),
              const SizedBox(height: 8),
              const Text(
                'You must complete this quiz before accessing the dashboard. It helps us understand your learning style better!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13, color: AppColors.grey),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    // Replace dashboard with CareerQuizScreen. After quiz is done,
                    // CareerQuizScreen navigates to CareerResultScreen which navigates to
                    // StudentHomeScreen(quizJustCompleted: true) — no loop.
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CareerQuizScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Start Quiz',
                      style: TextStyle(color: AppColors.white)),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () async {
                  await AuthService.logout();
                  if (!mounted) return;
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const WelcomeScreen(),
                    ),
                  );
                },
                child: const Text('Back to welcome'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDailyQuote() async {
    await Future.delayed(const Duration(seconds: 1));

    final shouldShow = await QuotesService.shouldShowQuoteToday();
    if (!shouldShow || !mounted) return;

    final quote = await QuotesService.getDailyQuote();
    if (quote == null || !mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Icon(CupertinoIcons.quote_bubble_fill,
                  color: AppColors.primary, size: 32),
            ),
            const SizedBox(height: 16),
            const Text('Quote of the Day',
                style: TextStyle(
                    fontSize: 14,
                    color: AppColors.grey,
                    fontWeight: FontWeight.w500)),
            const SizedBox(height: 12),
            Text(
              '"${quote['text'] ?? ''}"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                  height: 1.5),
            ),
            const SizedBox(height: 12),
            Text(
              '— ${quote['author'] ?? 'Unknown'}',
              style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Start my day! 🌟',
                    style: TextStyle(color: AppColors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadStudentName() async {
    // Try cache first
    final cached = await AuthService.getCachedProfile();
    if (cached != null && mounted) {
      setState(() {
        _studentName = cached['name'] ?? 'Student';
      });
      return;
    }

    // No cache — fetch from Firebase directly
    final user = AuthService.currentUser;
    if (user == null) return;

    final mobile = user.phoneNumber ?? '';
    final data = await AuthService.getStudentProfile(mobile);
    if (data != null && mounted) {
      setState(() {
        _studentName = data['name'] ?? 'Student';
      });
    }
  }

  String get _appointmentSummary {
    final appointment = _nextAppointment;
    if (appointment == null) return '';
    final date = appointment['date']?.toString().trim() ?? '';
    final time = appointment['time']?.toString().trim() ?? '';
    final session = (appointment['session'] ?? appointment['slot'])
        ?.toString()
        .trim();
    return [date, time, session ?? '']
        .where((part) => part.isNotEmpty)
        .join(' • ');
  }

  // Pages for bottom nav (index 0 = home/dashboard)
  void _onNavTap(int index) {
    if (index == 0) return;
    setState(() => _selectedIndex = index);

    Widget page;
    switch (index) {
      case 1:
        page = const MyAppointmentsScreen();
        break;
      case 2:
        page = const AiChatScreen();
        break;
      case 3:
        page = const StudentProfileScreen();
        break;
      default:
        return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    ).then((_) {
      // Returning from a tab restores Home as the active destination.
      if (mounted) setState(() => _selectedIndex = 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      backgroundColor: Colors.transparent,
      statusBarStyle: GlassStatusBarStyle.dark,
      appBar: GlassAppBar(
        centerTitle: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: const LinearGradient(
                colors: [Color(0xFF7C3AED), AppColors.primary],
              ),
            ),
            child: const Icon(
              CupertinoIcons.book_fill,
              size: 16,
              color: Colors.white,
            ),
          ),
        ),
        title: const Text(
          'UniPath',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: GlassRoundButton(
              icon: CupertinoIcons.arrow_right_square,
              size: 38,
              onTap: () {
                AuthService.logout().then((_) {
                  if (!mounted) return;
                  Navigator.pushAndRemoveUntil(
                    // ignore: use_build_context_synchronously
                    context,
                    MaterialPageRoute(
                        builder: (_) => const WelcomeScreen()),
                    (route) => false,
                  );
                });
              },
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),

              // ── Top Row: Greeting + Avatar ──
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, $_studentName! 👋',
                          style: const TextStyle(
                            color: AppColors.primaryDark,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Hope you\'re having a great day!',
                          style: TextStyle(
                            color: AppColors.grey,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Avatar
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          width: 2),
                    ),
                    child: const Icon(CupertinoIcons.person_fill,
                        color: AppColors.primary, size: 26),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // ── Feature Cards Grid ──
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.05,
                children: [
                  _FeatureCard(
                    icon: CupertinoIcons.calendar,
                    title: 'Book\nCounselling',
                    color: AppColors.primary,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const BookingScreen()),
                    ),
                  ),
                  _FeatureCard(
                    icon: CupertinoIcons.list_bullet,
                    title: 'My\nAppointments',
                    color: AppColors.blue,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const MyAppointmentsScreen()),
                    ),
                  ),
                  _FeatureCard(
                    icon: CupertinoIcons.chat_bubble_2_fill,
                    title: 'Feedback &\nThoughts',
                    color: AppColors.orange,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ThoughtsFeedbackScreen()),
                    ),
                  ),
                  _FeatureCard(
                    icon: CupertinoIcons.sparkles,
                    title: 'Chatbot\nSupport',
                    color: AppColors.green,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AiChatScreen()),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // ── Cognitive Level Test Banner ──
              _CognitiveLevelBanner(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const CognitiveQuizScreen()),
                ),
              ),

              const SizedBox(height: 20),

              // ── Upcoming Appointment Banner ──
              // Only shown when the student has a real upcoming appointment
              if (_nextAppointment != null)
                Semantics(
                  button: true,
                  label: 'View upcoming session: $_appointmentSummary',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const MyAppointmentsScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primary,
                            AppColors.primaryDark,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(CupertinoIcons.calendar,
                                color: AppColors.white, size: 26),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Upcoming Session',
                                  style: TextStyle(
                                    color: AppColors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  // e.g. "9 JUNE • 05:00 PM • Counselling Session"
                                  _appointmentSummary,
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(CupertinoIcons.chevron_forward,
                              color: AppColors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),

      // ── Floating liquid-glass navigation ──
      bottomBar: GlassTabBar.bottom(
        selectedIndex: _selectedIndex,
        onTabSelected: _onNavTap,
        indicatorColor: AppColors.primary.withValues(alpha: 0.14),
        selectedIconColor: AppColors.primary,
        unselectedIconColor: AppColors.grey,
        selectedLabelColor: AppColors.primary,
        unselectedLabelColor: AppColors.grey,
        tabs: const [
          GlassTab(
            icon: Icon(CupertinoIcons.house),
            activeIcon: Icon(CupertinoIcons.house_fill),
            label: 'Home',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.calendar),
            label: 'Sessions',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.chat_bubble_2),
            activeIcon: Icon(CupertinoIcons.chat_bubble_2_fill),
            label: 'Chat',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.person),
            activeIcon: Icon(CupertinoIcons.person_fill),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ── Cognitive Level Banner Widget ──
class _CognitiveLevelBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _CognitiveLevelBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Start Cognitive Level Test',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF3B0764), Color(0xFF5B21B6), Color(0xFF7C3AED)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5B21B6).withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left: icon + decorative circle
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.lightbulb_fill,
                    color: AppColors.white,
                    size: 28,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),

            // Middle: text content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '🧠  NEW TEST',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Cognitive Level Test',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Discover your cognitive strengths across 8 key areas',
                    style: TextStyle(
                      color: AppColors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Stats row
                  Row(
                    children: [
                      _StatChip(label: '20 Questions'),
                      const SizedBox(width: 8),
                      _StatChip(label: '10–12 mins'),
                      const SizedBox(width: 8),
                      _StatChip(label: '8 Domains'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Right: arrow button
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                CupertinoIcons.chevron_forward,
                color: AppColors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  const _StatChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 24,
      blur: 18,
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      semanticLabel: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GlassIconBadge(
            icon: icon,
            color: color,
            size: 50,
            radius: 15,
          ),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
