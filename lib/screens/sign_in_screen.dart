import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/auth_controller.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/common_widgets.dart';

class _RoleMeta {
  final String key;
  final String label;
  final String idLabel;
  final String idHint;
  final String description;
  final IconData icon;
  final IconData idIcon;

  const _RoleMeta({
    required this.key,
    required this.label,
    required this.idLabel,
    required this.idHint,
    required this.description,
    required this.icon,
    required this.idIcon,
  });
}

const List<_RoleMeta> _kRoles = [
  _RoleMeta(
    key: 'student',
    label: 'Student',
    idLabel: 'Registration Number',
    idHint: 'e.g. 22L31A0501',
    description: 'Submit leave or internship requests and track live approvals.',
    icon: Icons.school_outlined,
    idIcon: Icons.badge_outlined,
  ),
  _RoleMeta(
    key: 'faculty',
    label: 'Faculty',
    idLabel: 'Login ID',
    idHint: 'Enter your faculty login ID',
    description: 'Review assigned section requests and manage up to 2 CRs.',
    icon: Icons.co_present_outlined,
    idIcon: Icons.badge_outlined,
  ),
  _RoleMeta(
    key: 'hod',
    label: 'HOD',
    idLabel: 'Login ID',
    idHint: 'Enter your HOD login ID',
    description: 'Approve department requests (final decision for events).',
    icon: Icons.apartment_outlined,
    idIcon: Icons.badge_outlined,
  ),
  _RoleMeta(
    key: 'principal',
    label: 'Principal',
    idLabel: 'Username',
    idHint: 'Enter your username',
    description: 'Review and approve escalated internship permissions.',
    icon: Icons.account_balance_outlined,
    idIcon: Icons.person_outline_rounded,
  ),
  _RoleMeta(
    key: 'admin',
    label: 'Admin',
    idLabel: 'Username',
    idHint: 'Enter admin username',
    description: 'Manage departments, HODs, faculty, and student directories.',
    icon: Icons.admin_panel_settings_outlined,
    idIcon: Icons.person_outline_rounded,
  ),
];

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  int _selectedRoleIndex = 0;
  bool _obscurePassword = true;

  _RoleMeta get _role => _kRoles[_selectedRoleIndex];

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _selectRole(int index) {
    if (_selectedRoleIndex == index) return;
    setState(() {
      _selectedRoleIndex = index;
      _identifierCtrl.clear();
      _passwordCtrl.clear();
      _obscurePassword = true;
    });
    _formKey.currentState?.reset();
    context.read<AuthController>().clearError();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    if (!valid) {
      final issues = <String>[];
      final idErr = Validators.validateIdentifier(
        _identifierCtrl.text,
        label: _role.idLabel,
      );
      if (idErr != null) issues.add(idErr);
      final pwdErr = Validators.validatePassword(
        _passwordCtrl.text,
        required: true,
        minLen: 6,
      );
      if (pwdErr != null) issues.add(pwdErr);
      await showValidationPopup(
        context,
        title: 'Sign-in Validation',
        issues: issues,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    await context.read<AuthController>().signInWithRoleCredentials(
          _role.key,
          _identifierCtrl.text.trim(),
          _passwordCtrl.text,
        );
  }

  Future<void> _openStudentRegistration() async {
    final auth = context.read<AuthController>();
    auth.clearError();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _StudentRegisterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Column(
        children: [
          // VIIT-inspired top institutional utility bar with gold underline
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: AppTheme.brandGradient,
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.school_rounded,
                            size: 18,
                            color: AppTheme.crimson,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "VIGNAN'S INSTITUTE",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'OF INFORMATION TECHNOLOGY (A) · VISAKHAPATNAM',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Text(
                            'NAAC A+',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(height: 3, color: AppTheme.gold),
                ],
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Branded VIIT CampusPermit hero card
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                AppTheme.cardBorderBlue.withValues(alpha: 0.8),
                          ),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Positioned(
                              right: -28,
                              top: -28,
                              child: Container(
                                width: 110,
                                height: 110,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppTheme.primarySoft,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primarySoft,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: AppTheme.cardBorderBlue
                                                .withValues(alpha: 0.7),
                                          ),
                                        ),
                                        child: const Text(
                                          'DIGITAL PERMISSION PORTAL',
                                          style: TextStyle(
                                            color: AppTheme.primaryBright,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  RichText(
                                    text: const TextSpan(
                                      style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.6,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: 'Campus',
                                          style: TextStyle(
                                            color: AppTheme.primary,
                                          ),
                                        ),
                                        TextSpan(
                                          text: 'Permit',
                                          style: TextStyle(
                                            color: AppTheme.crimson,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Paperless leave & internship attendance approvals across Students, CRs, Faculty, HODs, and Principal.',
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Role-first Sign-In Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Form(
                          key: _formKey,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Select your role',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (int i = 0; i < _kRoles.length; i++)
                                    _RolePill(
                                      role: _kRoles[i],
                                      selected: _selectedRoleIndex == i,
                                      onTap: auth.busy
                                          ? null
                                          : () => _selectRole(i),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primarySoft,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppTheme.cardBorderBlue
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _role.icon,
                                      size: 16,
                                      color: AppTheme.primaryBright,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _role.description,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.textSecondary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Field 1: dynamic role identifier
                              TextFormField(
                                key: ValueKey('identifier_${_role.key}'),
                                controller: _identifierCtrl,
                                enabled: !auth.busy,
                                inputFormatters: [
                                  FilteringTextInputFormatter.deny(
                                    RegExp(r'\s'),
                                  ),
                                ],
                                textCapitalization: _role.key == 'student'
                                    ? TextCapitalization.characters
                                    : TextCapitalization.none,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                decoration: InputDecoration(
                                  labelText: _role.idLabel,
                                  hintText: _role.idHint,
                                  prefixIcon: Icon(_role.idIcon),
                                ),
                                validator: (v) => Validators.validateIdentifier(
                                  v,
                                  label: _role.idLabel,
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Field 2: password
                              TextFormField(
                                key: const ValueKey('login_password_field'),
                                controller: _passwordCtrl,
                                enabled: !auth.busy,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  hintText: 'Enter your password',
                                  prefixIcon:
                                      const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: (v) => Validators.validatePassword(
                                  v,
                                  required: true,
                                  minLen: 6,
                                ),
                              ),

                              if (auth.errorMessage != null) ...[
                                const SizedBox(height: 14),
                                ErrorBanner(
                                  message: auth.errorMessage!,
                                  onDismiss: auth.clearError,
                                ),
                              ],
                              const SizedBox(height: 18),

                              FilledButton(
                                onPressed: auth.busy ? null : _submit,
                                child: auth.busy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Sign In'),
                              ),

                              if (_role.key == 'student') ...[
                                const SizedBox(height: 8),
                                Center(
                                  child: TextButton(
                                    onPressed: auth.busy
                                        ? null
                                        : _openStudentRegistration,
                                    child: const Text(
                                      'New student? Register',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primaryBright,
                                      ),
                                    ),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 10),
                              const Row(
                                children: [
                                  Expanded(
                                      child: Divider(color: AppTheme.border)),
                                  Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      'or',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textMuted,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                      child: Divider(color: AppTheme.border)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: auth.busy
                                    ? null
                                    : () => auth.signInWithGoogle(),
                                icon: const Icon(
                                  Icons.login_rounded,
                                  size: 20,
                                  color: AppTheme.primaryBright,
                                ),
                                label: const Text('Sign in with Google'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "Vignan's Institute of Information Technology · Duvvada, Visakhapatnam\nNeed account help? Contact your College Admin.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textMuted,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  final _RoleMeta role;
  final bool selected;
  final VoidCallback? onTap;

  const _RolePill({
    required this.role,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.primary : AppTheme.surfaceSubtle,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? AppTheme.primary : AppTheme.borderStrong,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                role.icon,
                size: 16,
                color: selected ? AppTheme.gold : AppTheme.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                role.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Colors.white : AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentRegisterSheet extends StatefulWidget {
  const _StudentRegisterSheet();

  @override
  State<_StudentRegisterSheet> createState() => _StudentRegisterSheetState();
}

class _StudentRegisterSheetState extends State<_StudentRegisterSheet> {
  final _formKey = GlobalKey<FormState>();
  final _regCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _selectedDept;
  String? _selectedSection;
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthController>();
    if (auth.departments.isNotEmpty) {
      _selectedDept = auth.departments.first.id;
      _selectedSection = auth.departments.first.sections.first;
    }
  }

  @override
  void dispose() {
    _regCtrl.dispose();
    _nameCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  List<String> _sectionsFor(AuthController auth, String? deptId) {
    final match = auth.departments.where((d) => d.id == deptId);
    if (match.isNotEmpty) return match.first.sections;
    return const ['A', 'B', 'C'];
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    final issues = <String>[];
    final regErr = Validators.validateIdentifier(
      _regCtrl.text,
      label: 'Registration number',
      minLen: 3,
    );
    if (regErr != null) issues.add(regErr);
    final nameErr = Validators.validatePersonName(_nameCtrl.text);
    if (nameErr != null) issues.add(nameErr);
    if (_selectedDept == null || _selectedSection == null) {
      issues.add('Please choose your department and section.');
    }
    final pwdErr = Validators.validatePassword(_passwordCtrl.text);
    if (pwdErr != null) issues.add(pwdErr);
    if (_confirmCtrl.text.isEmpty) {
      issues.add('Re-enter your password to confirm.');
    } else if (_confirmCtrl.text != _passwordCtrl.text) {
      issues.add('Passwords do not match.');
    }
    if (!valid || issues.isNotEmpty) {
      await showValidationPopup(
        context,
        title: 'Registration Validation',
        issues: issues,
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final auth = context.read<AuthController>();
    final err = await auth.registerStudentWithCredentials(
      registrationNumber: _regCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      department: _selectedDept!,
      section: _selectedSection!,
      password: _passwordCtrl.text,
    );

    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _error = err;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (_selectedDept == null && auth.departments.isNotEmpty) {
      _selectedDept = auth.departments.first.id;
      _selectedSection = auth.departments.first.sections.first;
    }
    final sections = _sectionsFor(auth, _selectedDept);
    if (!sections.contains(_selectedSection) && sections.isNotEmpty) {
      _selectedSection = sections.first;
    }
    final strength = Validators.checkPasswordStrength(_passwordCtrl.text);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Student Self-Registration',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Create your account using your college registration number.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _regCtrl,
                  enabled: !_submitting,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Registration Number',
                    hintText: 'e.g. 22L31A0501',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) => Validators.validateIdentifier(
                    v,
                    label: 'Registration number',
                    minLen: 3,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameCtrl,
                  enabled: !_submitting,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    hintText: 'Enter your full name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) => Validators.validatePersonName(v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedDept,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    prefixIcon: Icon(Icons.apartment_rounded),
                  ),
                  items: auth.departments
                      .map(
                        (d) => DropdownMenuItem(
                          value: d.id,
                          child: Text(
                            '${d.id} — ${d.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _submitting
                      ? null
                      : (val) {
                          if (val == null) return;
                          setState(() {
                            _selectedDept = val;
                            _selectedSection = _sectionsFor(auth, val).first;
                          });
                        },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('reg_sec_$_selectedDept'),
                  initialValue: _selectedSection,
                  decoration: const InputDecoration(
                    labelText: 'Section',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  items: sections
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text('Section $s'),
                        ),
                      )
                      .toList(),
                  onChanged: _submitting
                      ? null
                      : (val) => setState(() => _selectedSection = val),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  enabled: !_submitting,
                  obscureText: _obscurePassword,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    hintText: 'Minimum 6 characters',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) => Validators.validatePassword(v),
                ),
                PasswordStrengthMeter(
                  score: strength.score,
                  label: strength.label,
                  color: strength.color,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmCtrl,
                  enabled: !_submitting,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                    hintText: 'Re-enter password',
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return 'Re-enter your password to confirm.';
                    }
                    if (v != _passwordCtrl.text) {
                      return 'Passwords do not match.';
                    }
                    return null;
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  ErrorBanner(
                    message: _error!,
                    onDismiss: () => setState(() => _error = null),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Create Student Account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
