import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/data/services/auth_service.dart';

class ThoughtsFeedScreen extends StatefulWidget {
  final bool showAppBar;
  const ThoughtsFeedScreen({super.key, this.showAppBar = true});

  @override
  State<ThoughtsFeedScreen> createState() => _ThoughtsScreenState();
}

class _ThoughtsScreenState extends State<ThoughtsFeedScreen> {
  final _thoughtController = TextEditingController();
  bool _isSubmitting = false;
  bool _isLoading = true;
  List<Map<String, dynamic>> _thoughts = [];

  @override
  void initState() {
    super.initState();
    _loadThoughts();
  }

  @override
  void dispose() {
    _thoughtController.dispose();
    super.dispose();
  }

  // ─── Load all thoughts ─────────────────────────────────────
  Future<void> _loadThoughts() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('thoughts')
          .orderBy('createdAt', descending: true)
          .get();

      final thoughts = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      if (mounted) {
        setState(() {
          _thoughts = thoughts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── Submit thought ────────────────────────────────────────
  Future<void> _submitThought() async {
    if (_thoughtController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please write something first!')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final cached = await AuthService.getCachedProfile();
      final department = cached?['department'] ?? '';

      await FirebaseFirestore.instance
          .collection('thoughts')
          .add({
        'text': _thoughtController.text.trim(),
        'department': department,
        'createdAt': FieldValue.serverTimestamp(),
        // Always anonymous — no name saved!
      });

      _thoughtController.clear();
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Thought shared anonymously! 💙'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );

      // Reload thoughts
      _loadThoughts();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e)),
        ),
      );
    }
  }

  // ─── Time ago helper ───────────────────────────────────────
  String _timeAgo(dynamic timestamp) {
    if (timestamp == null) return 'Just now';
    final date = (timestamp as dynamic).toDate();
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        // ── Composer ──
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
          child: GlassPanel(
            radius: 26,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(CupertinoIcons.chat_bubble_2_fill,
                        size: 14, color: AppColors.primary),
                    SizedBox(width: 7),
                    Text(
                      'What\'s on your mind today?',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _thoughtController,
                  maxLines: 3,
                  maxLength: 300,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    height: 1.45,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Share your thoughts anonymously…',
                    hintStyle: TextStyle(
                      color: AppColors.grey.withValues(alpha: 0.65),
                      fontSize: 13,
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.55),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(
                          color: AppColors.primary, width: 1.6),
                    ),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(CupertinoIcons.lock,
                        size: 13, color: AppColors.grey),
                    const SizedBox(width: 5),
                    const Expanded(
                      child: Text(
                        'Your identity is always kept private',
                        style: TextStyle(
                          color: AppColors.grey,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _isSubmitting ? null : _submitThought,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6D28D9), AppColors.primary],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppColors.primary.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2),
                              )
                            : const Text(
                                'Post',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // ── Thoughts list ──
        Expanded(
          child: _isLoading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.primary))
              : _thoughts.isEmpty
                  ? Center(
                      child: GlassPanel(
                        radius: 26,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 34, vertical: 32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            GlassIconBadge(
                              icon: CupertinoIcons.chat_bubble_2,
                              size: 62,
                              radius: 20,
                              iconSize: 28,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No thoughts shared yet!',
                              style: TextStyle(
                                color: AppColors.primaryDark,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Be the first to share',
                              style: TextStyle(
                                color: AppColors.grey,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                      itemCount: _thoughts.length,
                      itemBuilder: (context, index) {
                        final thought = _thoughts[index];
                        return _ThoughtCard(
                          thought: thought,
                          timeAgo: _timeAgo(thought['createdAt']),
                        );
                      },
                    ),
        ),
      ],
    );

    if (!widget.showAppBar) return content;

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
          'Share Your Thoughts',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: content,
    );
  }
}

// ── Thought Card ──────────────────────────────────────────────
class _ThoughtCard extends StatelessWidget {
  final Map<String, dynamic> thought;
  final String timeAgo;

  const _ThoughtCard({
    required this.thought,
    required this.timeAgo,
  });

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
            Container(
              width: 40,
              height: 40,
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
              child: const Icon(CupertinoIcons.person_fill,
                  color: AppColors.primary, size: 19),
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
                    thought['text'] ?? '',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13.8,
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
