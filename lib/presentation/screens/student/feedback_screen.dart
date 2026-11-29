import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/data/services/auth_service.dart';

class FeedbackScreen extends StatefulWidget {
  final bool showAppBar;
  const FeedbackScreen({super.key, this.showAppBar = true});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _rating = 4;
  final TextEditingController _feedbackController =
      TextEditingController();
  bool _postAnonymously = true;
  bool _isSubmitting = false;

  final List<String> _ratingLabels = [
    'Poor', 'Fair', 'Good', 'Great', 'Excellent'
  ];

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    if (_feedbackController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please write your feedback')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = AuthService.currentUser;
      final cached = await AuthService.getCachedProfile();
      final studentName = cached?['name'] ?? 'Student';
      final department = cached?['department'] ?? '';
      final mobile = AuthService.normalizeMobile(user?.phoneNumber ?? '');

      await FirebaseFirestore.instance
          .collection('feedback')
          .add({
        'rating': _rating,
        'ratingLabel': _ratingLabels[_rating - 1],
        'feedback': _feedbackController.text.trim(),
        'isAnonymous': _postAnonymously,
        'studentName':
            _postAnonymously ? 'Anonymous' : studentName,
        'department': department,
        'mobile': _postAnonymously ? '' : mobile,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      // Show success dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.green.withValues(alpha: 0.20),
                      AppColors.green.withValues(alpha: 0.06),
                    ],
                  ),
                  border: Border.all(
                    color: AppColors.green.withValues(alpha: 0.28),
                  ),
                ),
                child: const Icon(CupertinoIcons.checkmark_seal_fill,
                    color: AppColors.green, size: 38),
              ),
              const SizedBox(height: 18),
              const Text('Thank You!',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                      letterSpacing: -0.3)),
              const SizedBox(height: 8),
              const Text(
                'Your feedback has been submitted.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.grey),
              ),
              const SizedBox(height: 22),
              GlassPrimaryButton(
                label: 'Done',
                height: 48,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      );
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

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Rating card ─────────────────────────────
          GlassPanel(
            radius: 26,
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Column(
              children: [
                const Text(
                  'Rate your experience',
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final starIndex = index + 1;
                    final active = starIndex <= _rating;
                    return GestureDetector(
                      onTap: () => setState(() => _rating = starIndex),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Icon(
                          active
                              ? CupertinoIcons.star_fill
                              : CupertinoIcons.star,
                          color: active
                              ? const Color(0xFFFBBF24)
                              : AppColors.grey.withValues(alpha: 0.35),
                          size: 38,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    _ratingLabels[_rating - 1],
                    key: ValueKey(_rating),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Written feedback ────────────────────────
          GlassPanel(
            radius: 26,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(CupertinoIcons.pencil,
                        size: 15, color: AppColors.primary),
                    SizedBox(width: 7),
                    Text(
                      'Write your feedback',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder(
                  valueListenable: _feedbackController,
                  builder: (context, value, child) {
                    final charCount = value.text.length;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TextField(
                          controller: _feedbackController,
                          maxLength: 300,
                          maxLines: 5,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 14,
                            height: 1.45,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Share what worked, what didn\'t…',
                            hintStyle: TextStyle(
                              color: AppColors.grey.withValues(alpha: 0.65),
                              fontSize: 13.5,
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
                            contentPadding: const EdgeInsets.all(16),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$charCount / 300',
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Anonymous toggle ────────────────────────
          GlassPanel(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                GlassIconBadge(
                  icon: CupertinoIcons.eye_slash,
                  size: 42,
                  radius: 13,
                  iconSize: 20,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Post Anonymously',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Your identity will be kept private',
                        style: TextStyle(
                          color: AppColors.grey,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _postAnonymously,
                  onChanged: (val) => setState(() => _postAnonymously = val),
                  activeTrackColor: AppColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          GlassPrimaryButton(
            label: 'Submit Feedback',
            icon: CupertinoIcons.paperplane_fill,
            loading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submitFeedback,
          ),
          const SizedBox(height: 12),
        ],
      ),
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
          'Feedback',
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
