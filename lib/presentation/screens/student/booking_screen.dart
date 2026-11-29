import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/student/booking_success_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:unipath/data/services/auth_service.dart';

// ─────────────────────────────────────────
//  Screen 8 — Book Counselling
//  Save to: lib/screens/book_counselling_screen.dart
// ─────────────────────────────────────────

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookCounsellingScreenState();
}

class _BookCounsellingScreenState extends State<BookingScreen> {
  // ✅ FIX 1: Always start from the CURRENT month, not a hardcoded date
  late DateTime _focusedMonth;
  DateTime? _selectedDate;
  String? _selectedTime;
  String? _selectedCounsellor;
  bool _isLoading = false;

  // ── Times already booked (by anyone) for the selected date ──
  Set<String> _bookedTimes = {};
  bool _isCheckingTimes = false;

  // ✅ FIX 2: Compute today and the 30-day deadline once
  final DateTime _today = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  late final DateTime _maxDate;

  @override
  void initState() {
    super.initState();
    _focusedMonth = DateTime(_today.year, _today.month);
    _maxDate = _today.add(const Duration(days: 30));
  }

  final List<String> _times = [
    '12:00 PM',
    '02:00 PM',
    '03:00 PM',
    '04:00 PM',
    '05:00 PM',
  ];

  final List<String> _counsellors = [
    'Showmiya SHA',
    'Dr. Rekha B. Raveendran',
    'Ms. Nivedha S',
    'Mr. Kiran Prasadh',
    'Mr. Dhanush Prabhu Ram P K',
  ];

  // ✅ FIX 3: Block going to a month before the current month
  void _previousMonth() {
    final prevMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
    if (!prevMonth.isBefore(DateTime(_today.year, _today.month))) {
      setState(() => _focusedMonth = prevMonth);
    }
  }

  // ✅ FIX 4: Block going beyond the month that contains maxDate
  void _nextMonth() {
    final nextMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
    final maxMonth = DateTime(_maxDate.year, _maxDate.month);
    if (!nextMonth.isAfter(maxMonth)) {
      setState(() => _focusedMonth = nextMonth);
    }
  }

  String _monthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  // ✅ FIX 5: Holiday logic — every Sunday + 2nd & 3rd Saturday are holidays
  bool _isHoliday(DateTime day) {
    // Sunday (weekday == 7)
    if (day.weekday == DateTime.sunday) return true;

    // Saturday (weekday == 6) — check if it's the 2nd or 3rd Saturday
    if (day.weekday == DateTime.saturday) {
      // Count how many Saturdays have occurred in this month up to and including `day`
      int saturdayCount = 0;
      for (int d = 1; d <= day.day; d++) {
        final dt = DateTime(day.year, day.month, d);
        if (dt.weekday == DateTime.saturday) saturdayCount++;
      }
      // 2nd or 3rd Saturday → holiday
      if (saturdayCount == 2 || saturdayCount == 3) return true;
    }

    return false;
  }

  List<DateTime?> _buildCalendarDays() {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final lastDay = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0);
    // Offset: Mon=1 … Sun=7 → Mon column = 0
    final offset = firstDay.weekday == 7 ? 0 : firstDay.weekday - 1;

    List<DateTime?> days = [];

    for (int i = 0; i < offset; i++) {
      days.add(null);
    }
    for (int i = 1; i <= lastDay.day; i++) {
      days.add(DateTime(_focusedMonth.year, _focusedMonth.month, i));
    }
    while (days.length % 7 != 0) {
      days.add(null);
    }

    return days;
  }

  // ── Fetch which times are already booked for a given date ──
  Future<void> _loadBookedTimes(DateTime date) async {
    final dateStr = '${date.day} ${_monthName(date.month)} ${date.year}';
    setState(() => _isCheckingTimes = true);
    try {
      // Availability lives in a PII-free projection so students never query
      // the appointments collection (which contains names and mobile numbers).
      final snap = await FirebaseFirestore.instance
          .collection('appointment_slots')
          .where('date', isEqualTo: dateStr)
          .get();

      final taken = <String>{};
      for (final doc in snap.docs) {
        final status = doc.data()['status'] as String? ?? 'pending';
        if (status != 'cancelled') {
          final time = doc.data()['time'] as String?;
          if (time != null) taken.add(time);
        }
      }

      if (!mounted) return;
      setState(() {
        _bookedTimes = taken;
        // If the previously selected time just became unavailable
        // (e.g. someone else booked it while this screen was open),
        // deselect it.
        if (_selectedTime != null && _bookedTimes.contains(_selectedTime)) {
          _selectedTime = null;
        }
        _isCheckingTimes = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCheckingTimes = false);
    }
  }

  Future<void> _confirmBooking() async {
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a date')));
      return;
    }
    if (_selectedCounsellor == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a counsellor')));
      return;
    }
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a time')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final dateStr =
          '${_selectedDate!.day} ${_monthName(_selectedDate!.month)} ${_selectedDate!.year}';

      // Check the PII-free availability projection, not raw appointments.
      final existing = await FirebaseFirestore.instance
          .collection('appointment_slots')
          .where('date', isEqualTo: dateStr)
          .where('time', isEqualTo: _selectedTime)
          .get();

      final isTaken = existing.docs.any((doc) {
        final status = doc.data()['status'] as String? ?? 'pending';
        return status != 'cancelled';
      });

      if (isTaken) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'This time slot is already booked. Please choose another time.'),
          ),
        );
        return;
      }

      final cached = await AuthService.getCachedProfile();
      final user = AuthService.currentUser;
      final studentName = cached?['name'] ?? 'Student';
      final studentDept = cached?['department'] ?? '';
      final studentMobile = AuthService.normalizeMobile(
          user?.phoneNumber ??
              cached?['mobile'] as String? ??
              '');
      final studentEmail = (user?.email ?? cached?['email'] ?? '')
          .toString()
          .toLowerCase();
      final studentYear = cached?['year'] ?? '';

      final appointmentRef =
          FirebaseFirestore.instance.collection('appointments').doc();

      final batch = FirebaseFirestore.instance.batch();
      batch.set(appointmentRef, {
        'studentName': studentName,
        'department': studentDept,
        'mobile': studentMobile,
        'email': studentEmail,
        'year': studentYear,
        'date': dateStr,
        'dateTimestamp': _selectedDate,
        'time': _selectedTime,
        'counsellor': _selectedCounsellor,
        'session': 'Counselling Session',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(
        FirebaseFirestore.instance
            .collection('appointment_slots')
            .doc(appointmentRef.id),
        {
          'appointmentId': appointmentRef.id,
          'date': dateStr,
          'time': _selectedTime,
          'counsellor': _selectedCounsellor,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
      await batch.commit();

      await _notifyFaculty(
        appointmentId: appointmentRef.id,
        studentName: studentName,
        date: dateStr,
        time: _selectedTime!,
        counsellor: _selectedCounsellor!,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BookingSuccessScreen(
            date: dateStr,
            time: _selectedTime!,
            counsellor: _selectedCounsellor!,
            session: 'Counselling Session',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e)),
        ),
      );
    }
  }

  Future<void> _notifyFaculty({
    required String appointmentId,
    required String studentName,
    required String date,
    required String time,
    required String counsellor,
  }) async {
    try {
      // The notification ID matches its appointment so rules can verify
      // the booking belongs to the signed-in student.
      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(appointmentId)
          .set({
        'appointmentId': appointmentId,
        'type': 'new_booking',
        'title': 'New Counselling Booking',
        'message':
            '$studentName has booked a session on $date at $time with $counsellor',
        'studentName': studentName,
        'date': date,
        'time': time,
        'counsellor': counsellor,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Notification failure shouldn't block booking
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = _buildCalendarDays();
    final dayHeaders = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final atCurrentMonth = _focusedMonth.year == _today.year &&
        _focusedMonth.month == _today.month;
    final atMaxMonth =
        _focusedMonth.year == _maxDate.year && _focusedMonth.month == _maxDate.month;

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
          'Book Counselling',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 34),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Calendar ────────────────────────────────
            GlassPanel(
              radius: 26,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassRoundButton(
                        icon: CupertinoIcons.chevron_left,
                        size: 34,
                        color: atCurrentMonth
                            ? AppColors.grey.withValues(alpha: 0.4)
                            : AppColors.primary,
                        onTap: atCurrentMonth ? null : _previousMonth,
                      ),
                      Column(
                        children: [
                          Text(
                            '${_monthName(_focusedMonth.month)} ${_focusedMonth.year}',
                            style: const TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Pick a day within 30 days',
                            style: TextStyle(
                              color: AppColors.grey,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                      GlassRoundButton(
                        icon: CupertinoIcons.chevron_right,
                        size: 34,
                        color: atMaxMonth
                            ? AppColors.grey.withValues(alpha: 0.4)
                            : AppColors.primary,
                        onTap: atMaxMonth ? null : _nextMonth,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: dayHeaders
                        .map(
                          (d) => Expanded(
                            child: Center(
                              child: Text(
                                d,
                                style: TextStyle(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.65),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: days.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 5,
                      crossAxisSpacing: 5,
                      childAspectRatio: 1,
                    ),
                    itemBuilder: (context, index) {
                      final day = days[index];
                      if (day == null) return const SizedBox();

                      final isSelected = _selectedDate != null &&
                          _selectedDate!.day == day.day &&
                          _selectedDate!.month == day.month &&
                          _selectedDate!.year == day.year;

                      final isToday = _today.day == day.day &&
                          _today.month == day.month &&
                          _today.year == day.year;

                      final isPast = day.isBefore(_today);
                      final isBeyondRange = day.isAfter(_maxDate);
                      final isHoliday = _isHoliday(day);
                      final isDisabled = isPast || isBeyondRange || isHoliday;

                      return GestureDetector(
                        onTap: isDisabled
                            ? null
                            : () {
                                setState(() {
                                  _selectedDate = day;
                                  _selectedTime = null;
                                });
                                _loadBookedTimes(day);
                              },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: isSelected
                                ? const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF6D28D9),
                                      AppColors.primary,
                                    ],
                                  )
                                : null,
                            color: isSelected
                                ? null
                                : isToday
                                    ? AppColors.primary.withValues(alpha: 0.14)
                                    : Colors.white.withValues(alpha: 0.30),
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : isToday
                                      ? AppColors.primary
                                          .withValues(alpha: 0.35)
                                      : Colors.white.withValues(alpha: 0.55),
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.30),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              '${day.day}',
                              style: TextStyle(
                                color: isDisabled
                                    ? AppColors.grey.withValues(alpha: 0.32)
                                    : isSelected
                                        ? Colors.white
                                        : isToday
                                            ? AppColors.primary
                                            : AppColors.primaryDark,
                                fontWeight: isSelected || isToday
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _legendDot(AppColors.primary, 'Selected'),
                      const SizedBox(width: 14),
                      _legendDot(
                        AppColors.primary.withValues(alpha: 0.18),
                        'Today',
                      ),
                      const SizedBox(width: 14),
                      _legendDot(
                        AppColors.grey.withValues(alpha: 0.25),
                        'Unavailable',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // ── Time ────────────────────────────────────
            Row(
              children: [
                const Icon(CupertinoIcons.time,
                    size: 15, color: AppColors.primary),
                const SizedBox(width: 7),
                const Text(
                  'Select Time',
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (_isCheckingTimes) ...[
                  const SizedBox(width: 10),
                  const SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.primary),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: _times.map((time) {
                final isSelected = _selectedTime == time;
                final isBooked = _bookedTimes.contains(time);
                return GestureDetector(
                  onTap: isBooked
                      ? null
                      : () => setState(() => _selectedTime = time),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: isSelected && !isBooked
                          ? const LinearGradient(
                              colors: [Color(0xFF6D28D9), AppColors.primary],
                            )
                          : null,
                      color: isSelected && !isBooked
                          ? null
                          : isBooked
                              ? Colors.white.withValues(alpha: 0.20)
                              : Colors.white.withValues(alpha: 0.55),
                      border: Border.all(
                        color: isSelected && !isBooked
                            ? Colors.transparent
                            : Colors.white.withValues(alpha: 0.75),
                      ),
                      boxShadow: isSelected && !isBooked
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.28),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      time,
                      style: TextStyle(
                        color: isBooked
                            ? AppColors.grey.withValues(alpha: 0.5)
                            : isSelected
                                ? Colors.white
                                : AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        decoration: isBooked
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),

            // ── Counsellor ──────────────────────────────
            Row(
              children: const [
                Icon(CupertinoIcons.person_2_fill,
                    size: 15, color: AppColors.primary),
                SizedBox(width: 7),
                Text(
                  'Select Counsellor',
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: _counsellors.map((counsellor) {
                final isSelected = _selectedCounsellor == counsellor;
                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedCounsellor = counsellor),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 11),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: isSelected
                          ? const LinearGradient(
                              colors: [Color(0xFF6D28D9), AppColors.primary],
                            )
                          : null,
                      color: isSelected
                          ? null
                          : Colors.white.withValues(alpha: 0.55),
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : Colors.white.withValues(alpha: 0.75),
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.28),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      counsellor,
                      style: TextStyle(
                        color:
                            isSelected ? Colors.white : AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),

            GlassPrimaryButton(
              label: 'Confirm Booking',
              icon: CupertinoIcons.checkmark_seal_fill,
              loading: _isLoading,
              onPressed: _isLoading ? null : _confirmBooking,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: AppColors.grey, fontSize: 10),
        ),
      ],
    );
  }
}
