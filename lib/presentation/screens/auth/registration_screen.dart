import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:unipath/data/services/auth_service.dart';
import 'package:unipath/data/services/email_otp_service.dart';
import 'package:unipath/core/theme/app_theme.dart';
import 'package:unipath/core/utils/auth_error_message.dart';
import 'package:unipath/core/utils/validators.dart';
import 'package:unipath/presentation/widgets/glass/glass_components.dart';
import 'package:unipath/presentation/screens/auth/email_otp_screen.dart';
import 'package:unipath/presentation/screens/auth/student_login_screen.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dobController = TextEditingController();
  final _parentContactController = TextEditingController();
  final _yearOfPassingController = TextEditingController();

  String _selectedGender = 'Male';
  String _selectedDepartment = 'B.Sc Computer Science';
  String _selectedYear = '1st Year';
  String _selected12thMajor = 'Science';
  bool _isLoading = false;

  final List<String> _genders = ['Male', 'Female', 'Other'];

  final List<String> _departments = [
    // School of Commerce
    'B.Com Computer Applications',
    'B.Com Professional Accounting',
    'B.Com Information Technology',
    'B.Com Banking',
    'B.Com Business Analytics',
    'B.Com Accounting & Finance',
    'M.Com Finance and Control',
    // School of Computational Science
    'B.Sc Computer Science',
    'BCA',
    'B.Sc Information Technology',
    'B.Sc AI & ML',
    'B.Sc Computer Science with Data Science',
    'B.Sc Internet of Things',
    'BCA Business Analytics',
    'M.Sc Data Science',
    // School of Life Sciences
    'B.Sc Biotechnology',
    'B.Sc Microbiology',
    'B.Sc Food Science and Nutrition',
    'M.Sc Biotechnology',
    'M.Sc Microbiology',
    'M.Sc Food Science and Nutrition',
    // School of Management
    'BBA Computer Applications',
    'BBA International Business',
    'BBA Logistics',
    'BBA Aviation Management',
    // School of Creative Sciences
    'B.Sc CS & HM',
    'B.Sc Costume Design and Fashion',
    'B.Sc Visual Communication',
    // School of Investigative Science
    'B.Sc Digital and Cyber Forensic Science',
    'B.A Criminology',
    'B.Sc Forensic Science',
    'B.Sc Psychology',
    'M.A Criminology',
    'M.Sc Forensic Science',
    // School of Liberal Arts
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
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    _parentContactController.dispose();
    _yearOfPassingController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final email = _emailController.text.trim().toLowerCase();
    final profile = <String, dynamic>{
      'mobile': AuthService.normalizeMobile(_phoneController.text.trim()),
      'name': _nameController.text.trim(),
      'email': email,
      'gender': _selectedGender,
      'dob': _dobController.text.trim(),
      'department': _selectedDepartment,
      'year': _selectedYear,
      'major12th': _selected12thMajor,
      'yearOfPassing': _yearOfPassingController.text.trim(),
      'parentContact': _parentContactController.text.trim(),
    };

    try {
      // The draft is only claimed after the Brevo OTP proves email ownership.
      await AuthService.savePendingProfile(profile);
      await EmailOTPService.sendOTP(email);

      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => EmailOtpScreen(
            email: email,
            isRegistration: true,
          ),
        ),
      );
    } catch (e) {
      // Never leave a profile waiting to be claimed if the code could not
      // be sent.
      await AuthService.clearPendingProfile();
      await AuthService.clearLoggedInEmail();
      if (mounted) {
        setState(() => _isLoading = false);
        _showError(friendlyAuthError(e));
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType type = TextInputType.text,
    String? fieldType,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF3B0764))),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: type,
          validator: (v) {
            if (v == null || v.isEmpty) {
              return '$label is required';
            }
            if (fieldType == 'name') {
              if (!isValidPersonName(v)) {
                return 'Enter a name of at least 3 letters';
              }
            }
            if (fieldType == 'email' && !isValidEmail(v)) {
              return 'Enter a valid email address';
            }
            if (fieldType == 'phone') {
              if (v.length != 10 ||
                  !RegExp(r'^[0-9]+$').hasMatch(v)) {
                return 'Enter valid 10-digit mobile number';
              }
            }
            if (fieldType == 'parentPhone') {
              if (v.length != 10 ||
                  !RegExp(r'^[0-9]+$').hasMatch(v)) {
                return 'Enter valid 10-digit parent number';
              }
            }
            if (fieldType == 'dob') {
              if (!RegExp(r'^\d{2}/\d{2}/\d{4}$')
                  .hasMatch(v)) {
                return 'Enter date as DD/MM/YYYY';
              }
            }
            if (fieldType == 'year') {
              if (v.length != 4 ||
                  !RegExp(r'^[0-9]+$').hasMatch(v)) {
                return 'Enter valid 4-digit year';
              }
              final yr = int.tryParse(v);
              if (yr == null || yr < 1990 || yr > 2030) {
                return 'Enter a year between 1990 and 2030';
              }
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
                color: AppColors.grey, fontSize: 13),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.75)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                  color: Color(0xFF5B21B6), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                  color: Colors.red, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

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
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF3B0764))),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          items: items
              .map((e) => DropdownMenuItem(
                  value: e,
                  child: Text(e,
                      overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.75)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                  color: Color(0xFF5B21B6), width: 2),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Mobile Number',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF3B0764))),
        const SizedBox(height: 6),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          maxLength: 10,
          validator: (v) {
            if (v == null || v.isEmpty) {
              return 'Mobile number is required';
            }
            if (v.length != 10 ||
                !RegExp(r'^[0-9]+$').hasMatch(v)) {
              return 'Enter valid 10-digit mobile number';
            }
            return null;
          },
          decoration: InputDecoration(
            counterText: '',
            hintText: '98765 43210',
            hintStyle: const TextStyle(
                color: AppColors.grey, fontSize: 13),
            prefixIcon: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 14),
              child: const Text('🇮🇳 +91',
                  style: TextStyle(fontSize: 14)),
            ),
            prefixIconConstraints: const BoxConstraints(
                minWidth: 0, minHeight: 0),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.75)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                  color: Color(0xFF5B21B6), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                  color: Colors.red, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 14),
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
          'Create Account',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────
              GlassPanel(
                radius: 26,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF7C3AED), AppColors.primary],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: const Icon(
                        CupertinoIcons.person_badge_plus,
                        size: 26,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Join UniPath',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                              letterSpacing: -0.3,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Fill in your details to get started',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Form fields ───────────────────────────
              GlassPanel(
                radius: 26,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      'Full Name',
                      _nameController,
                      fieldType: 'name',
                      hint: 'Enter your full name',
                    ),
                    _buildPhoneField(),
                    _buildTextField(
                      'Email Address',
                      _emailController,
                      type: TextInputType.emailAddress,
                      fieldType: 'email',
                      hint: 'example@email.com',
                    ),
                    _buildDropdown(
                      'Gender',
                      _selectedGender,
                      _genders,
                      (v) => setState(() => _selectedGender = v!),
                    ),
                    _buildTextField(
                      'Date of Birth',
                      _dobController,
                      fieldType: 'dob',
                      hint: 'DD/MM/YYYY',
                    ),
                    _buildDropdown(
                      'Department',
                      _selectedDepartment,
                      _departments,
                      (v) => setState(() => _selectedDepartment = v!),
                    ),
                    _buildDropdown(
                      'Year',
                      _selectedYear,
                      _years,
                      (v) => setState(() => _selectedYear = v!),
                    ),
                    _buildDropdown(
                      '12th Standard Major',
                      _selected12thMajor,
                      _majors,
                      (v) => setState(() => _selected12thMajor = v!),
                    ),
                    _buildTextField(
                      'Year of Passing',
                      _yearOfPassingController,
                      type: TextInputType.number,
                      fieldType: 'year',
                      hint: 'e.g. 2024',
                    ),
                    _buildTextField(
                      'Parent Contact Number',
                      _parentContactController,
                      type: TextInputType.phone,
                      fieldType: 'parentPhone',
                      hint: '98765 43210',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              GlassPrimaryButton(
                label: 'Create Account',
                icon: CupertinoIcons.person_badge_plus,
                loading: _isLoading,
                onPressed: _isLoading ? null : _register,
              ),
              const SizedBox(height: 16),

              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(
                        color: AppColors.grey,
                        fontSize: 13,
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Login',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const StudentLoginScreen(),
                          ),
                        ),
                        child: const Text(
                          'Login',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
