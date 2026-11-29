import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/student/feedback_screen.dart';
import 'package:unipath/presentation/screens/student/thoughts_feed_screen.dart';

class ThoughtsFeedbackScreen extends StatefulWidget {
  const ThoughtsFeedbackScreen({super.key});

  @override
  State<ThoughtsFeedbackScreen> createState() =>
      _FeedbackThoughtsScreenState();
}

class _FeedbackThoughtsScreenState extends State<ThoughtsFeedbackScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
                    label: 'Feedback',
                    icon: CupertinoIcons.star_fill,
                    index: 0,
                    controller: _tabController,
                  ),
                  _GlassTabButton(
                    label: 'Thoughts',
                    icon: CupertinoIcons.chat_bubble_2_fill,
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
              children: const [
                FeedbackScreen(showAppBar: false),
                ThoughtsFeedScreen(showAppBar: false),
              ],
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
                  Icon(
                    icon,
                    size: 14,
                    color: active ? Colors.white : AppColors.grey,
                  ),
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
