import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class _RoleMeta {
  final String key;
  final String label;
  final String idLabel;
  final String idHint;
  final IconData icon;
  final IconData idIcon;

  const _RoleMeta({
    required this.key,
    required this.label,
    required this.idLabel,
    required this.idHint,
    required this.icon,
    required this.idIcon,
  });
}

const List<_RoleMeta> _kRoles = [
  _RoleMeta(
    key: 'student',
    label: 'Student',
    idLabel: 'Registration Number',
    idHint: 'e.g. 22CSE001',
    icon: Icons.school_outlined,
    idIcon: Icons.badge_outlined,
  ),
  _RoleMeta(
    key: 'faculty',
    label: 'Faculty',
    idLabel: 'Login ID',
    idHint: 'Enter your faculty login ID',
    icon: Icons.co_present_outlined,
    idIcon: Icons.badge_outlined,
  ),
  _RoleMeta(
    key: 'hod',
    label: 'HOD',
    idLabel: 'Login ID',
    idHint: 'Enter your HOD login ID',
    icon: Icons.apartment_outlined,
    idIcon: Icons.badge_outlined,
  ),
  _RoleMeta(
    key: 'principal',
    label: 'Principal',
    idLabel: 'Username',
    idHint: 'Enter your username',
    icon: Icons.account_balance_outlined,
    idIcon: Icons.person_outline_rounded,
  ),
  _RoleMeta(
    key: 'admin',
    label: 'Admin',
    idLabel: 'Username',
    idHint: 'Enter admin username',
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
    if (!_formKey.currentState!.validate()) return;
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Branded academic header
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppTheme.primary, AppTheme.primaryBright],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.verified_user_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'CampusPermit',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Fast, paperless attendance permissions for students, faculty, HODs, and college leadership.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Sign-in card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Select your role',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textSecondary,
                                letterSpacing: 0.1,
                              ),
                            ),
                            const SizedBox(height: 10),
                            // FIRST option: Role selector pills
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
                            const SizedBox(height: 20),

                            // Exactly TWO dynamic input fields
                            TextFormField(
                              key: ValueKey('identifier_${_role.key}'),
                              controller: _identifierCtrl,
                              enabled: !auth.busy,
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
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Enter your ${_role.idLabel.toLowerCase()}.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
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
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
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
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return 'Enter your password.';
                                }
                                return null;
                              },
                            ),

                            if (auth.errorMessage != null) ...[
                              const SizedBox(height: 14),
                              ErrorBanner(message: auth.errorMessage!),
                            ],
                            const SizedBox(height: 18),

                            // Primary button: Sign In
                            FilledButton(
                              onPressed: auth.busy ? null : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.primary,
                                minimumSize: const Size.fromHeight(50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: auth.busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Sign In',
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),

                            // Student self-registration link
                            if (_role.key == 'student') ...[
                              const SizedBox(height: 10),
                              Center(
                                child: TextButton(
                                  onPressed: auth.busy
                                      ? null
                                      : _openStudentRegistration,
                                  child: const Text(
                                    'New student? Register',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.primaryBright,
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            // Secondary divider + Google Sign-In
                            const SizedBox(height: 12),
                            Row(
                              children: const [
                                Expanded(child: Divider(color: AppTheme.border)),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 12),
                                  child: Text(
                                    'or',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Expanded(child: Divider(color: AppTheme.border)),
                              ],
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: auth.busy
                                  ? null
                                  : () => auth.signInWithGoogle(),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                backgroundColor: AppTheme.surface,
                                side: const BorderSide(color: AppTheme.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.login_rounded,
                                size: 20,
                                color: AppTheme.primary,
                              ),
                              label: const Text(
                                'Sign in with Google',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Need help signing in? Contact your College Admin\nto activate or reset your credentials.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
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
      color: selected ? AppTheme.primary : const Color(0xFFF8FAFC),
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
              color: selected ? AppTheme.primary : AppTheme.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                role.icon,
                size: 16,
                color: selected ? Colors.white : AppTheme.textSecondary,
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
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDept == null || _selectedSection == null) {
      setState(() => _error = 'Please choose your department and section.');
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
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
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Create your CampusPermit account using your college registration number.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _regCtrl,
                  enabled: !_submitting,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Registration Number',
                    hintText: 'e.g. 22CSE001',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 2) {
                      return 'Enter your college registration number.';
                    }
                    return null;
                  },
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
                  validator: (v) {
                    if (v == null || v.trim().length < 2) {
                      return 'Enter your full name.';
                    }
                    return null;
                  },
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
                  validator: (v) {
                    if (v == null || v.length < 6) {
                      return 'Password must be at least 6 characters.';
                    }
                    return null;
                  },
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
                    if (v != _passwordCtrl.text) {
                      return 'Passwords do not match.';
                    }
                    return null;
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  ErrorBanner(message: _error!),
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
