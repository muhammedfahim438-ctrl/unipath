import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';

class FeedbackInboxScreen extends StatefulWidget {
  const FeedbackInboxScreen({super.key});

  @override
  State<FeedbackInboxScreen> createState() => _AdminFeedbackScreenState();
}

class _AdminFeedbackScreenState extends State<FeedbackInboxScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedDept = 'All Departments';
  List<Map<String, dynamic>> _feedbackData = [];
  List<Map<String, dynamic>> _thoughtsData = [];
  bool _isLoading = true;

  final List<String> _departments = [
    'All Departments',
    'B.Com Computer Applications',
    'B.Com Professional Accounting',
    'B.Com Information Technology',
    'B.Com Banking',
    'B.Com Business Analytics',
    'B.Com Accounting & Finance',
    'M.Com Finance and Control',
    'B.Sc Computer Science',
    'BCA',
    'B.Sc Information Technology',
    'B.Sc AI & ML',
    'B.Sc Computer Science with Data Science',
    'B.Sc Internet of Things',
    'BCA Business Analytics',
    'M.Sc Data Science',
    'B.Sc Biotechnology',
    'B.Sc Microbiology',
    'B.Sc Food Science and Nutrition',
    'M.Sc Biotechnology',
    'M.Sc Microbiology',
    'M.Sc Food Science and Nutrition',
    'BBA Computer Applications',
    'BBA International Business',
    'BBA Logistics',
    'BBA Aviation Management',
    'B.Sc CS & HM',
    'B.Sc Costume Design and Fashion',
    'B.Sc Visual Communication',
    'B.Sc Digital and Cyber Forensic Science',
    'B.A Criminology',
    'B.Sc Forensic Science',
    'B.Sc Psychology',
    'M.A Criminology',
    'M.Sc Forensic Science',
    'B.A English Literature',
    'Master of Social Work',
  ];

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

  // ─── Load feedback and thoughts from Firebase ─────────────
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      Query feedbackQuery = FirebaseFirestore.instance
          .collection('feedback')
          .orderBy('createdAt', descending: true);

      if (_selectedDept != 'All Departments') {
        feedbackQuery = feedbackQuery.where('department',
            isEqualTo: _selectedDept);
      }

      final feedbackSnap = await feedbackQuery.get();

      final thoughtsSnap = await FirebaseFirestore.instance
          .collection('thoughts')
          .orderBy('createdAt', descending: true)
          .get();

      if (mounted) {
        setState(() {
          _feedbackData = feedbackSnap.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            data['id'] = doc.id;
            return data;
          }).toList();

          _thoughtsData = thoughtsSnap.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();

          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── Time ago helper ───────────────────────────────────────
  String _timeAgo(dynamic timestamp) {
    if (timestamp == null) return 'Just now';
    try {
      final date = timestamp.toDate();
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (e) {
      return '';
    }
  }

  // ─── Format date ───────────────────────────────────────────
  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return '';
    try {
      final date = timestamp.toDate();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${date.day} ${months[date.month - 1]} ${date.year}';
    } catch (e) {
      return '';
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
          'Feedback & Thoughts',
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
          // ── Department filter ───────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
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
                            .map((d) => DropdownMenuItem(
                                value: d,
                                child: Text(d, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedDept = val);
                            _loadData();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ── Frosted segmented tabs ──────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GlassPanel(
              radius: 20,
              blur: 18,
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  _GlassTabButton(
                    label: 'Feedback',
                    count: _feedbackData.length,
                    icon: CupertinoIcons.star_fill,
                    index: 0,
                    controller: _tabController,
                  ),
                  _GlassTabButton(
                    label: 'Thoughts',
                    count: _thoughtsData.length,
                    icon: CupertinoIcons.chat_bubble_2_fill,
                    index: 1,
                    controller: _tabController,
                  ),
                ],
              ),
            ),
          ),

          // ── Tab content ─────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primary))
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _feedbackData.isEmpty
                          ? _buildEmpty(
                              'No feedback yet',
                              'Student feedback will show up here',
                              CupertinoIcons.star,
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 14, 20, 30),
                              itemCount: _feedbackData.length,
                              itemBuilder: (context, index) {
                                final item = _feedbackData[index];
                                return _FeedbackCard(
                                  item: item,
                                  date: _formatDate(item['createdAt']),
                                );
                              },
                            ),
                      _thoughtsData.isEmpty
                          ? _buildEmpty(
                              'No thoughts yet',
                              'Anonymous thoughts will show up here',
                              CupertinoIcons.chat_bubble_2,
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 14, 20, 30),
                              itemCount: _thoughtsData.length,
                              itemBuilder: (context, index) {
                                final item = _thoughtsData[index];
                                return _ThoughtCard(
                                  item: item,
                                  timeAgo: _timeAgo(item['createdAt']),
                                );
                              },
                            ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(String message, String hint, IconData icon) {
    return Center(
      child: GlassPanel(
        radius: 26,
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassIconBadge(icon: icon, size: 62, radius: 20, iconSize: 28),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassTabButton extends StatelessWidget {
  const _GlassTabButton({
    required this.label,
    required this.count,
    required this.icon,
    required this.index,
    required this.controller,
  });

  final String label;
  final int count;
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
                    '$label ($count)',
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

// ── Feedback Card ─────────────────────────────────────────────
class _FeedbackCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final String date;

  const _FeedbackCard({required this.item, required this.date});

  @override
  Widget build(BuildContext context) {
    final name = item['studentName'] ?? 'Anonymous';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'A';
    final rating = (item['rating'] as num?)?.toInt() ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassPanel(
        radius: 22,
        blur: 18,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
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
                      initials,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                Text(
                  date,
                  style: const TextStyle(color: AppColors.grey, fontSize: 10.5),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Row(
              children: List.generate(
                5,
                (i) => Icon(
                  i < rating ? CupertinoIcons.star_fill : CupertinoIcons.star,
                  color: i < rating
                      ? const Color(0xFFFBBF24)
                      : AppColors.grey.withValues(alpha: 0.35),
                  size: 17,
                ),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              item['feedback'] ?? '',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            if (item['department'] != null &&
                item['department'].toString().isNotEmpty) ...[
              const SizedBox(height: 9),
              GlassPill(
                label: item['department'],
                dense: true,
                color: AppColors.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Thought Card ──────────────────────────────────────────────
class _ThoughtCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final String timeAgo;

  const _ThoughtCard({required this.item, required this.timeAgo});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassPanel(
        radius: 22,
        blur: 18,
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassIconBadge(
              icon: CupertinoIcons.person_fill,
              size: 42,
              radius: 21,
              iconSize: 19,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Anonymous',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        timeAgo,
                        style: const TextStyle(
                          color: AppColors.grey,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    item['text'] ?? '',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13.5,
                      height: 1.5,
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
}
