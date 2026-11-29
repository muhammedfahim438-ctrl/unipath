import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/core/utils/validators.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/auth/registration_screen.dart';
import 'package:unipath/presentation/screens/student/student_home_screen.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<StudentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dobController = TextEditingController();
  final _parentContactController = TextEditingController();
  final _yearOfPassingController = TextEditingController();

  String _selectedGender = 'Male';
  String _selectedDepartment = 'B.Sc Computer Science';
  String _selectedYear = '1st Year';
  String _selected12thMajor = 'Science';
  String _mobileNumber = '';
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isEditing = false;
  bool _needsSetup = false;
  String? _loadError;

  final List<String> _genders = ['Male', 'Female', 'Other'];
  final List<String> _departments = [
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
  final List<String> _years = [
    '1st Year', '2nd Year', '3rd Year', '4th Year'
  ];
  final List<String> _majors = [
    'Science', 'Commerce', 'Arts', 'Vocational'
  ];

  @override
  void initState() {
    super.initState();
    _emailController.text = AuthService.currentUser?.email ?? '';
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _dobController.dispose();
    _parentContactController.dispose();
    _yearOfPassingController.dispose();
    super.dispose();
  }

  // ─── Fill all fields from Firestore data ──────────────────
  void _fillFields(Map<String, dynamic> data) {
    _nameController.text          = data['name']          ?? '';
    _emailController.text         = data['email'] ?? AuthService.currentUser?.email ?? '';
    _dobController.text           = data['dob']           ?? '';
    _parentContactController.text = data['parentContact'] ?? '';
    _yearOfPassingController.text = data['yearOfPassing'] ?? '';

    _selectedGender = _genders.contains(data['gender'])
        ? data['gender'] : _genders[0];
    _selectedDepartment = _departments.contains(data['department'])
        ? data['department'] : _departments[0];
    _selectedYear = _years.contains(data['year'])
        ? data['year'] : _years[0];
    _selected12thMajor = _majors.contains(data['major12th'])
        ? data['major12th'] : _majors[0];
  }

  // ─── FIXED: Load profile using saved mobile from prefs ────
  Future<void> _loadProfile() async {
    _needsSetup = false;
    _loadError = null;
    try {
      // 1. Try Firebase Auth phone number first
      String? mobile = AuthService.currentUser?.phoneNumber;

      // 2. Fall back to mobile saved in SharedPreferences at login
      if (mobile == null || mobile.isEmpty) {
        mobile = await AuthService.getLoggedInMobile();
      }

      // 3. Fall back to cached profile's mobile field
      if (mobile == null || mobile.isEmpty) {
        final cached = await AuthService.getCachedProfile();
        mobile = cached?['mobile'] as String?;
      }

      if (mobile == null || mobile.isEmpty) {
        if (mounted) setState(() => _needsSetup = true);
        return;
      }

      if (mounted) setState(() => _mobileNumber = mobile!);

      // Try Firestore (skip cache since we want fresh data)
      final data = await AuthService.getStudentProfile(mobile);
      if (!mounted) return;
      if (data == null) {
        setState(() => _loadError =
            'We could not load your profile. Check your connection and try again.');
        return;
      }
      setState(() {
        _needsSetup = false;
        _loadError = null;
        _fillFields(data);
      });
    } catch (e) {
      debugPrint('StudentProfileScreen _loadProfile error: $e');
      if (mounted) {
        setState(() => _loadError =
            'We could not load your profile. Check your connection and try again.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── Save updated profile ──────────────────────────────────
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      await AuthService.updateStudentProfile(
        mobile: _mobileNumber,
        data: {
          'name':          _nameController.text.trim(),
          'gender':        _selectedGender,
          'dob':           _dobController.text.trim(),
          'department':    _selectedDepartment,
          'year':          _selectedYear,
          'major12th':     _selected12thMajor,
          'yearOfPassing': _yearOfPassingController.text.trim(),
          'parentContact': _parentContactController.text.trim(),
        },
      );

      if (!mounted) return;
      setState(() {
        _isSaving  = false;
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile updated successfully!'),
          backgroundColor: const Color(0xFF5B21B6),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ─── Go to dashboard ───────────────────────────────────────
  void _goToDashboard() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
          builder: (context) => const StudentHomeScreen()),
      (route) => false,
    );
  }

  // ─── Read only field ───────────────────────────────────────
  Widget _buildReadOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark)),
        const SizedBox(height: 7),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.38),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value.isEmpty ? 'Not available' : value,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.grey),
                ),
              ),
              const Icon(CupertinoIcons.lock,
                  size: 15, color: AppColors.grey),
            ],
          ),
        ),
        const SizedBox(height: 15),
      ],
    );
  }

  // ─── Text field ────────────────────────────────────────────
  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
    String? fieldType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark)),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: type,
          enabled: _isEditing,
          style: const TextStyle(fontSize: 14, color: AppColors.ink),
          validator: (v) {
            if (v == null || v.isEmpty) {
              return '$label is required';
            }
            if (fieldType == 'email' && !isValidEmail(v)) {
              return 'Enter a valid email address';
            }
            if (fieldType == 'phone') {
              if (v.length != 10 || !RegExp(r'^[0-9]+$').hasMatch(v)) {
                return 'Enter valid 10-digit number';
              }
            }
            if (fieldType == 'dob') {
              if (!RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(v)) {
                return 'Enter date as DD/MM/YYYY';
              }
            }
            if (fieldType == 'year') {
              if (v.length != 4 || !RegExp(r'^[0-9]+$').hasMatch(v)) {
                return 'Enter valid 4-digit year';
              }
            }
            return null;
          },
          decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            fillColor: _isEditing
                ? Colors.white.withValues(alpha: 0.62)
                : Colors.white.withValues(alpha: 0.32),
            filled: true,
            suffixIcon: !_isEditing
                ? const Icon(CupertinoIcons.lock,
                    size: 15, color: AppColors.grey)
                : null,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.7)),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.5)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.6),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: AppColors.red, width: 1.6),
            ),
          ),
        ),
        const SizedBox(height: 15),
      ],
    );
  }

  // ─── Dropdown field ────────────────────────────────────────
  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String?> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark)),
        const SizedBox(height: 7),
        IgnorePointer(
          ignoring: !_isEditing,
          child: DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            style: const TextStyle(fontSize: 14, color: AppColors.ink),
            icon: const Icon(CupertinoIcons.chevron_down,
                size: 16, color: AppColors.grey),
            items: items
                .map((e) => DropdownMenuItem(
                    value: e,
                    child: Text(e, overflow: TextOverflow.ellipsis)))
                .toList(),
            onChanged: onChanged,
            decoration: InputDecoration(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              fillColor: _isEditing
                  ? Colors.white.withValues(alpha: 0.62)
                  : Colors.white.withValues(alpha: 0.32),
              filled: true,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.7)),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.6),
              ),
            ),
          ),
        ),
        const SizedBox(height: 15),
      ],
    );
  }

  Widget _buildSetupState() {
    final needsSetup = _needsSetup;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: GlassPanel(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassIconBadge(
                icon: needsSetup
                    ? CupertinoIcons.person_badge_plus
                    : CupertinoIcons.wifi_exclamationmark,
                size: 62,
                radius: 20,
                iconSize: 28,
              ),
              const SizedBox(height: 18),
              Text(
                needsSetup ? 'Finish your student profile' : 'Profile unavailable',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                needsSetup
                    ? 'This email is signed in, but no student profile is linked to it. Complete registration to book sessions and take assessments.'
                    : _loadError ?? 'We could not load your profile.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.grey,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              GlassPrimaryButton(
                label: 'Complete registration',
                icon: CupertinoIcons.person_badge_plus,
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RegistrationScreen()),
                    (route) => false,
                  );
                },
              ),
              if (_loadError != null) ...[
                const SizedBox(height: 12),
                GlassSecondaryButton(
                  label: 'Retry',
                  icon: CupertinoIcons.refresh,
                  onPressed: _loadProfile,
                ),
              ],
            ],
          ),
        ),
      ),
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
          'My Profile',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          if (!_needsSetup && _loadError == null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: GlassRoundButton(
                icon: _isEditing
                    ? CupertinoIcons.checkmark
                    : CupertinoIcons.pencil,
                size: 38,
                onTap: () {
                  if (_isEditing) {
                    _saveProfile();
                  } else {
                    setState(() => _isEditing = true);
                  }
                },
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _needsSetup || _loadError != null
              ? _buildSetupState()
              : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                child: Column(
                  children: [
                    // ── Identity card ───────────────────────
                    GlassPanel(
                      radius: 26,
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFF7C3AED),
                                      AppColors.primary,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.3),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  CupertinoIcons.person_fill,
                                  size: 34,
                                  color: Colors.white,
                                ),
                              ),
                              if (_isEditing)
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.primary,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      CupertinoIcons.pencil,
                                      size: 12,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _nameController.text.isNotEmpty
                                      ? _nameController.text
                                      : 'Student',
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryDark,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _selectedDepartment,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.grey,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                GlassPill(
                                  label: _selectedYear,
                                  icon: CupertinoIcons.calendar,
                                  dense: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Details form ────────────────────────
                    GlassPanel(
                      radius: 26,
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                CupertinoIcons.person_crop_circle,
                                size: 17,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 7),
                              Text(
                                'Personal details',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _buildReadOnlyField('Mobile Number', _mobileNumber),
                          _buildTextField('Full Name', _nameController),
                          _buildReadOnlyField(
                              'Email Address', _emailController.text),
                          _buildDropdown('Gender', _selectedGender, _genders,
                              (v) => setState(() => _selectedGender = v!)),
                          _buildTextField('Date of Birth', _dobController,
                              fieldType: 'dob'),
                          _buildDropdown(
                              'Department',
                              _selectedDepartment,
                              _departments,
                              (v) => setState(() => _selectedDepartment = v!)),
                          _buildDropdown('Year', _selectedYear, _years,
                              (v) => setState(() => _selectedYear = v!)),
                          _buildDropdown(
                              '12th Standard Major',
                              _selected12thMajor,
                              _majors,
                              (v) => setState(() => _selected12thMajor = v!)),
                          _buildTextField(
                              'Year of Passing', _yearOfPassingController,
                              type: TextInputType.number, fieldType: 'year'),
                          _buildTextField(
                              'Parent Contact Number', _parentContactController,
                              type: TextInputType.phone, fieldType: 'phone'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Go to Dashboard ──────────────────────
                    if (!_isEditing)
                      GlassPrimaryButton(
                        label: 'Go to Dashboard',
                        icon: CupertinoIcons.house_fill,
                        onPressed: _goToDashboard,
                      ),

                    // ── Save / Cancel ────────────────────────
                    if (_isEditing)
                      Row(
                        children: [
                          Expanded(
                            child: GlassSecondaryButton(
                              label: 'Cancel',
                              icon: CupertinoIcons.xmark,
                              onPressed: () =>
                                  setState(() => _isEditing = false),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GlassPrimaryButton(
                              label: 'Save',
                              icon: CupertinoIcons.checkmark,
                              loading: _isSaving,
                              onPressed: _isSaving ? null : _saveProfile,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
    );
  }
}
