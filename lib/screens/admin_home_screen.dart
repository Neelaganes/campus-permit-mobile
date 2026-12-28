import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/auth_controller.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/common_widgets.dart';
import 'student_home_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  List<PermissionRequest> _requests = const [];
  RequestStats _stats = const RequestStats();
  List<StudentRecord> _students = const [];
  List<FacultyRecord> _faculty = const [];
  List<HodRecord> _hods = const [];
  List<AccountRoleRecord> _principals = const [];
  List<AccountRoleRecord> _admins = const [];
  List<DepartmentConfig> _departments = const [];

  bool _loading = true;
  String? _error;

  // Request tab filters
  final _reqSearchCtrl = TextEditingController();
  String _reqSearch = '';
  String _reqStatus = 'all';
  String _reqDept = 'all';

  // Directory search
  final _studentSearchCtrl = TextEditingController();
  String _studentSearch = '';
  final _facultySearchCtrl = TextEditingController();
  String _facultySearch = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 6, vsync: this);
    _tabCtrl.addListener(() {
      if (!_tabCtrl.indexIsChanging) setState(() {});
    });
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _reqSearchCtrl.dispose();
    _studentSearchCtrl.dispose();
    _facultySearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthController>();
    final api = auth.api;
    try {
      final results = await Future.wait([
        api.listRequests(scope: 'all'),
        api.fetchStats(),
        api.adminListStudents(),
        api.adminListFaculty(),
        api.adminListHods(),
        api.adminListPrincipals(),
        api.adminListAdmins(),
        api.fetchDepartments(),
      ]);
      if (!mounted) return;
      setState(() {
        _requests = results[0] as List<PermissionRequest>;
        _stats = results[1] as RequestStats;
        _students = results[2] as List<StudentRecord>;
        _faculty = results[3] as List<FacultyRecord>;
        _hods = results[4] as List<HodRecord>;
        _principals = results[5] as List<AccountRoleRecord>;
        _admins = results[6] as List<AccountRoleRecord>;
        _departments = results[7] as List<DepartmentConfig>;
        _loading = false;
      });
      auth.refreshDepartments();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<bool> _confirmDelete(String title, String body) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.rejected),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return res == true;
  }

  Future<void> _openResetPasswordDialog({
    required String role,
    required String recordId,
    required String displayName,
  }) async {
    final formKey = GlobalKey<FormState>();
    final pwdCtrl = TextEditingController();
    bool obscure = true;
    bool saving = false;
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Reset Password · $displayName'),
          content: Form(
            key: formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Set a new sign-in password for this ${role.toUpperCase()} account.',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: pwdCtrl,
                  obscureText: obscure,
                  enabled: !saving,
                  decoration: InputDecoration(
                    labelText: 'New Password',
                    hintText: 'Minimum 6 characters',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setDialogState(() => obscure = !obscure),
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) => Validators.validatePassword(v),
                ),
                if (err != null) ...[
                  const SizedBox(height: 10),
                  ErrorBanner(message: err!),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) {
                        final pwdErr =
                            Validators.validatePassword(pwdCtrl.text);
                        await showValidationPopup(
                          ctx,
                          title: 'Password Validation',
                          issues: [?pwdErr],
                        );
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        err = null;
                      });
                      try {
                        await context.read<AuthController>().api.adminSetPassword(
                              role: role,
                              recordId: recordId,
                              newPassword: pwdCtrl.text,
                            );
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        _snack('Password updated for $displayName.');
                      } catch (e) {
                        setDialogState(() {
                          err = e.toString();
                          saving = false;
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save Password'),
            ),
          ],
        ),
      ),
    );
    pwdCtrl.dispose();
  }

  List<String> _sectionsForDept(String? deptId) {
    final match = _departments.where((d) => d.id == deptId);
    if (match.isNotEmpty) return match.first.sections;
    return const ['A', 'B', 'C'];
  }

  // ---- Student Dialog ----
  Future<void> _openStudentForm([StudentRecord? existing]) async {
    final formKey = GlobalKey<FormState>();
    final regCtrl =
        TextEditingController(text: existing?.registrationNumber ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final emailCtrl = TextEditingController(
      text: (existing != null && !existing.email.endsWith('@campuspermit.app'))
          ? existing.email
          : '',
    );
    final pwdCtrl = TextEditingController();
    String? dept = existing?.department.isNotEmpty == true
        ? existing!.department
        : (_departments.isNotEmpty ? _departments.first.id : 'CSE');
    final initialSecs = _sectionsForDept(dept);
    String? section = existing?.section.isNotEmpty == true &&
            initialSecs.contains(existing!.section)
        ? existing.section
        : initialSecs.first;
    bool obscure = true;
    bool saving = false;
    String? err;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDS) {
          final secs = _sectionsForDept(dept);
          if (!secs.contains(section)) section = secs.first;
          return AlertDialog(
            title: Text(existing == null ? 'Add Student' : 'Edit Student'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: regCtrl,
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Registration Number',
                        hintText: 'e.g. 22L31A0501',
                      ),
                      validator: (v) => Validators.validateIdentifier(
                        v,
                        label: 'Registration Number',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Full Name'),
                      validator: (v) => Validators.validatePersonName(v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _departments.any((d) => d.id == dept)
                          ? dept
                          : (_departments.isNotEmpty
                              ? _departments.first.id
                              : null),
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Department'),
                      items: _departments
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
                      onChanged: (v) {
                        if (v == null) return;
                        setDS(() {
                          dept = v;
                          section = _sectionsForDept(v).first;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      key: ValueKey('adm_stu_sec_$dept'),
                      initialValue: section,
                      decoration: const InputDecoration(labelText: 'Section'),
                      items: secs
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text('Section $s'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setDS(() => section = v),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email (optional)',
                        hintText: 'For Google Sign-In linking',
                      ),
                      validator: Validators.validateOptionalEmail,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: pwdCtrl,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: existing == null
                            ? 'Initial Password (optional)'
                            : 'Set Password (leave blank to keep)',
                        hintText: 'Min 6 characters',
                        helperText: existing == null
                            ? null
                            : 'Leave blank when editing name, dept, or section.',
                        helperMaxLines: 2,
                        suffixIcon: IconButton(
                          onPressed: () => setDS(() => obscure = !obscure),
                          icon: Icon(
                            obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) =>
                          Validators.validatePassword(v, required: false),
                    ),
                    if (err != null) ...[
                      const SizedBox(height: 10),
                      ErrorBanner(message: err!),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) {
                          final issues = <String>[];
                          final regErr = Validators.validateIdentifier(
                            regCtrl.text,
                            label: 'Registration Number',
                          );
                          if (regErr != null) issues.add(regErr);
                          final nameErr =
                              Validators.validatePersonName(nameCtrl.text);
                          if (nameErr != null) issues.add(nameErr);
                          final emailErr =
                              Validators.validateOptionalEmail(emailCtrl.text);
                          if (emailErr != null) issues.add(emailErr);
                          final pwdErr = Validators.validatePassword(
                            pwdCtrl.text,
                            required: false,
                          );
                          if (pwdErr != null) issues.add(pwdErr);
                          await showValidationPopup(
                            ctx,
                            title: 'Student Form Validation',
                            issues: issues,
                          );
                          return;
                        }
                        setDS(() {
                          saving = true;
                          err = null;
                        });
                        try {
                          await context
                              .read<AuthController>()
                              .api
                              .adminSaveStudent(
                                id: existing?.id,
                                registrationNumber: regCtrl.text,
                                name: nameCtrl.text,
                                department: dept ?? '',
                                section: section ?? 'A',
                                email: emailCtrl.text,
                                password: pwdCtrl.text.isEmpty
                                    ? null
                                    : pwdCtrl.text,
                              );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop(true);
                        } catch (e) {
                          setDS(() {
                            err = e.toString();
                            saving = false;
                          });
                        }
                      },
                child: Text(saving ? 'Saving...' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
    regCtrl.dispose();
    nameCtrl.dispose();
    emailCtrl.dispose();
    pwdCtrl.dispose();

    if (saved == true) {
      _snack(existing == null ? 'Student added.' : 'Student updated.');
      await _loadAll();
    }
  }

  // ---- Faculty Dialog ----
  Future<void> _openFacultyForm([FacultyRecord? existing]) async {
    final formKey = GlobalKey<FormState>();
    final idCtrl =
        TextEditingController(text: existing?.registrationNumber ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final emailCtrl = TextEditingController(
      text: (existing != null && !existing.email.endsWith('@campuspermit.app'))
          ? existing.email
          : '',
    );
    final pwdCtrl = TextEditingController();
    String? dept = existing?.department.isNotEmpty == true
        ? existing!.department
        : (_departments.isNotEmpty ? _departments.first.id : 'CSE');
    final initialSecs = _sectionsForDept(dept);
    String? section = existing?.assignedSection.isNotEmpty == true &&
            initialSecs.contains(existing!.assignedSection)
        ? existing.assignedSection
        : initialSecs.first;
    bool obscure = true;
    bool saving = false;
    String? err;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDS) {
          final secs = _sectionsForDept(dept);
          if (!secs.contains(section)) section = secs.first;
          return AlertDialog(
            title: Text(existing == null ? 'Add Faculty' : 'Edit Faculty'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: idCtrl,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Login ID',
                        hintText: 'e.g. FAC-CSE-A',
                      ),
                      validator: (v) =>
                          Validators.validateIdentifier(v, label: 'Login ID'),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Full Name'),
                      validator: (v) => Validators.validatePersonName(v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: _departments.any((d) => d.id == dept)
                          ? dept
                          : (_departments.isNotEmpty
                              ? _departments.first.id
                              : null),
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Department'),
                      items: _departments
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
                      onChanged: (v) {
                        if (v == null) return;
                        setDS(() {
                          dept = v;
                          section = _sectionsForDept(v).first;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      key: ValueKey('adm_fac_sec_$dept'),
                      initialValue: section,
                      decoration:
                          const InputDecoration(labelText: 'Assigned Section'),
                      items: secs
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text('Section $s'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setDS(() => section = v),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email (optional)',
                        hintText: 'For Google Sign-In linking',
                      ),
                      validator: Validators.validateOptionalEmail,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: pwdCtrl,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: existing == null
                            ? 'Initial Password (optional)'
                            : 'Set Password (leave blank to keep)',
                        hintText: 'Min 6 characters',
                        helperText: existing == null
                            ? null
                            : 'Leave blank when editing name, dept, or section.',
                        helperMaxLines: 2,
                        suffixIcon: IconButton(
                          onPressed: () => setDS(() => obscure = !obscure),
                          icon: Icon(
                            obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) =>
                          Validators.validatePassword(v, required: false),
                    ),
                    if (err != null) ...[
                      const SizedBox(height: 10),
                      ErrorBanner(message: err!),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) {
                          final issues = <String>[];
                          final idErr = Validators.validateIdentifier(
                            idCtrl.text,
                            label: 'Login ID',
                          );
                          if (idErr != null) issues.add(idErr);
                          final nameErr =
                              Validators.validatePersonName(nameCtrl.text);
                          if (nameErr != null) issues.add(nameErr);
                          final emailErr =
                              Validators.validateOptionalEmail(emailCtrl.text);
                          if (emailErr != null) issues.add(emailErr);
                          final pwdErr = Validators.validatePassword(
                            pwdCtrl.text,
                            required: false,
                          );
                          if (pwdErr != null) issues.add(pwdErr);
                          await showValidationPopup(
                            ctx,
                            title: 'Faculty Form Validation',
                            issues: issues,
                          );
                          return;
                        }
                        setDS(() {
                          saving = true;
                          err = null;
                        });
                        try {
                          await context
                              .read<AuthController>()
                              .api
                              .adminSaveFaculty(
                                id: existing?.id,
                                registrationNumber: idCtrl.text,
                                loginId: idCtrl.text,
                                name: nameCtrl.text,
                                department: dept ?? '',
                                assignedSection: section ?? 'A',
                                email: emailCtrl.text,
                                password: pwdCtrl.text.isEmpty
                                    ? null
                                    : pwdCtrl.text,
                              );
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop(true);
                        } catch (e) {
                          setDS(() {
                            err = e.toString();
                            saving = false;
                          });
                        }
                      },
                child: Text(saving ? 'Saving...' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
    idCtrl.dispose();
    nameCtrl.dispose();
    emailCtrl.dispose();
    pwdCtrl.dispose();

    if (saved == true) {
      _snack(existing == null ? 'Faculty added.' : 'Faculty updated.');
      await _loadAll();
    }
  }

  // ---- HOD Dialog ----
  Future<void> _openHodForm([HodRecord? existing]) async {
    final formKey = GlobalKey<FormState>();
    final idCtrl =
        TextEditingController(text: existing?.registrationNumber ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final emailCtrl = TextEditingController(
      text: (existing != null && !existing.email.endsWith('@campuspermit.app'))
          ? existing.email
          : '',
    );
    final pwdCtrl = TextEditingController();
    String? dept = existing?.department.isNotEmpty == true
        ? existing!.department
        : (_departments.isNotEmpty ? _departments.first.id : 'CSE');
    bool obscure = true;
    bool saving = false;
    String? err;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDS) => AlertDialog(
          title: Text(existing == null ? 'Add HOD' : 'Edit HOD'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: idCtrl,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Login ID',
                      hintText: 'e.g. HOD-CSE',
                    ),
                    validator: (v) =>
                        Validators.validateIdentifier(v, label: 'Login ID'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (v) => Validators.validatePersonName(v),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _departments.any((d) => d.id == dept)
                        ? dept
                        : (_departments.isNotEmpty
                            ? _departments.first.id
                            : null),
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Department'),
                    items: _departments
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
                    onChanged: (v) => setDS(() => dept = v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email (optional)',
                      hintText: 'For Google Sign-In linking',
                    ),
                    validator: Validators.validateOptionalEmail,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: pwdCtrl,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: existing == null
                          ? 'Initial Password (optional)'
                          : 'Set Password (leave blank to keep)',
                      hintText: 'Min 6 characters',
                      helperText: existing == null
                          ? null
                          : 'Leave blank when editing name or department.',
                      helperMaxLines: 2,
                      suffixIcon: IconButton(
                        onPressed: () => setDS(() => obscure = !obscure),
                        icon: Icon(
                          obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        Validators.validatePassword(v, required: false),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    ErrorBanner(message: err!),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) {
                        final issues = <String>[];
                        final idErr = Validators.validateIdentifier(
                          idCtrl.text,
                          label: 'Login ID',
                        );
                        if (idErr != null) issues.add(idErr);
                        final nameErr =
                            Validators.validatePersonName(nameCtrl.text);
                        if (nameErr != null) issues.add(nameErr);
                        final emailErr =
                            Validators.validateOptionalEmail(emailCtrl.text);
                        if (emailErr != null) issues.add(emailErr);
                        final pwdErr = Validators.validatePassword(
                          pwdCtrl.text,
                          required: false,
                        );
                        if (pwdErr != null) issues.add(pwdErr);
                        await showValidationPopup(
                          ctx,
                          title: 'HOD Form Validation',
                          issues: issues,
                        );
                        return;
                      }
                      setDS(() {
                        saving = true;
                        err = null;
                      });
                      try {
                        await context.read<AuthController>().api.adminSaveHod(
                              id: existing?.id,
                              registrationNumber: idCtrl.text,
                              loginId: idCtrl.text,
                              name: nameCtrl.text,
                              department: dept ?? '',
                              email: emailCtrl.text,
                              password:
                                  pwdCtrl.text.isEmpty ? null : pwdCtrl.text,
                            );
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop(true);
                      } catch (e) {
                        setDS(() {
                          err = e.toString();
                          saving = false;
                        });
                      }
                    },
              child: Text(saving ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
    idCtrl.dispose();
    nameCtrl.dispose();
    emailCtrl.dispose();
    pwdCtrl.dispose();

    if (saved == true) {
      _snack(existing == null ? 'HOD added.' : 'HOD updated.');
      await _loadAll();
    }
  }

  // ---- Principal / Admin Dialog ----
  Future<void> _openRoleAccountForm({required String role}) async {
    final isPrincipal = role == 'principal';
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final pwdCtrl = TextEditingController();
    bool obscure = true;
    bool saving = false;
    String? err;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDS) => AlertDialog(
          title: Text(isPrincipal ? 'Add Principal' : 'Add Admin'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (v) => Validators.validatePersonName(v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: userCtrl,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      hintText: 'e.g. principal',
                    ),
                    validator: (v) =>
                        Validators.validateIdentifier(v, label: 'Username'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email (optional)',
                      hintText: 'For Google Sign-In linking',
                    ),
                    validator: Validators.validateOptionalEmail,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: pwdCtrl,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: 'Initial Password (optional)',
                      hintText: 'Min 6 characters',
                      suffixIcon: IconButton(
                        onPressed: () => setDS(() => obscure = !obscure),
                        icon: Icon(
                          obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        Validators.validatePassword(v, required: false),
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    ErrorBanner(message: err!),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) {
                        final issues = <String>[];
                        final nameErr =
                            Validators.validatePersonName(nameCtrl.text);
                        if (nameErr != null) issues.add(nameErr);
                        final userErr = Validators.validateIdentifier(
                          userCtrl.text,
                          label: 'Username',
                        );
                        if (userErr != null) issues.add(userErr);
                        final emailErr =
                            Validators.validateOptionalEmail(emailCtrl.text);
                        if (emailErr != null) issues.add(emailErr);
                        final pwdErr = Validators.validatePassword(
                          pwdCtrl.text,
                          required: false,
                        );
                        if (pwdErr != null) issues.add(pwdErr);
                        await showValidationPopup(
                          ctx,
                          title: isPrincipal
                              ? 'Principal Form Validation'
                              : 'Admin Form Validation',
                          issues: issues,
                        );
                        return;
                      }
                      setDS(() {
                        saving = true;
                        err = null;
                      });
                      try {
                        final api = context.read<AuthController>().api;
                        if (isPrincipal) {
                          await api.adminCreatePrincipal(
                            name: nameCtrl.text,
                            username: userCtrl.text,
                            email: emailCtrl.text,
                            password:
                                pwdCtrl.text.isEmpty ? null : pwdCtrl.text,
                          );
                        } else {
                          await api.adminCreateAdmin(
                            name: nameCtrl.text,
                            username: userCtrl.text,
                            email: emailCtrl.text,
                            password:
                                pwdCtrl.text.isEmpty ? null : pwdCtrl.text,
                          );
                        }
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop(true);
                      } catch (e) {
                        setDS(() {
                          err = e.toString();
                          saving = false;
                        });
                      }
                    },
              child: Text(saving ? 'Saving...' : 'Create'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    userCtrl.dispose();
    emailCtrl.dispose();
    pwdCtrl.dispose();

    if (saved == true) {
      _snack(isPrincipal ? 'Principal account added.' : 'Admin account added.');
      await _loadAll();
    }
  }

  // ---- Department Dialog ----
  Future<void> _openDepartmentForm([DepartmentConfig? existing]) async {
    final formKey = GlobalKey<FormState>();
    final idCtrl = TextEditingController(text: existing?.id ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final secCtrl = TextEditingController(
      text: existing != null ? existing.sections.join(', ') : 'A, B, C',
    );
    bool saving = false;
    String? err;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDS) => AlertDialog(
          title: Text(existing == null ? 'Add Department' : 'Edit Department'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: idCtrl,
                    enabled: existing == null,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Department Code',
                      hintText: 'e.g. CSE',
                    ),
                    validator: Validators.validateDeptCode,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Department Name',
                      hintText: 'Computer Science & Engineering',
                    ),
                    validator: (v) => Validators.validatePersonName(
                      v,
                      label: 'Department Name',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: secCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Sections (comma-separated)',
                      hintText: 'A, B, C',
                    ),
                    validator: Validators.validateSectionsCsv,
                  ),
                  if (err != null) ...[
                    const SizedBox(height: 10),
                    ErrorBanner(message: err!),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) {
                        final issues = <String>[];
                        final codeErr =
                            Validators.validateDeptCode(idCtrl.text);
                        if (codeErr != null) issues.add(codeErr);
                        final nameErr = Validators.validatePersonName(
                          nameCtrl.text,
                          label: 'Department Name',
                        );
                        if (nameErr != null) issues.add(nameErr);
                        final secErr =
                            Validators.validateSectionsCsv(secCtrl.text);
                        if (secErr != null) issues.add(secErr);
                        await showValidationPopup(
                          ctx,
                          title: 'Department Form Validation',
                          issues: issues,
                        );
                        return;
                      }
                      final sections = secCtrl.text
                          .split(',')
                          .map((s) => s.trim().toUpperCase())
                          .where((s) => s.isNotEmpty)
                          .toList();
                      if (sections.isEmpty) {
                        setDS(() => err = 'Enter at least one section.');
                        return;
                      }
                      setDS(() {
                        saving = true;
                        err = null;
                      });
                      try {
                        await context
                            .read<AuthController>()
                            .api
                            .adminUpsertDepartment(
                              id: idCtrl.text.trim().toUpperCase(),
                              name: nameCtrl.text.trim(),
                              sections: sections,
                            );
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop(true);
                      } catch (e) {
                        setDS(() {
                          err = e.toString();
                          saving = false;
                        });
                      }
                    },
              child: Text(saving ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
    idCtrl.dispose();
    nameCtrl.dispose();
    secCtrl.dispose();

    if (saved == true) {
      _snack(existing == null ? 'Department added.' : 'Department updated.');
      await _loadAll();
    }
  }

  Future<void> _openAdminRequestDetail(PermissionRequest req) async {
    final deleted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AdminRequestDetailSheet(request: req),
    );
    if (deleted == true) {
      _snack('Request deleted.');
      await _loadAll();
    }
  }

  Widget? _buildFab() {
    switch (_tabCtrl.index) {
      case 1:
        return FloatingActionButton.extended(
          onPressed: () => _openStudentForm(),
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Add Student'),
        );
      case 2:
        return FloatingActionButton.extended(
          onPressed: () => _openFacultyForm(),
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Add Faculty'),
        );
      case 3:
        return FloatingActionButton.extended(
          onPressed: () => _openHodForm(),
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Add HOD'),
        );
      case 5:
        return FloatingActionButton.extended(
          onPressed: () => _openDepartmentForm(),
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_business_rounded),
          label: const Text('Add Dept'),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final profile = auth.profile!;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Admin Console'),
            Text(
              profile.displayName.isNotEmpty
                  ? profile.displayName
                  : 'College Administrator',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: auth.busy ? null : () => auth.signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Requests'),
            Tab(text: 'Students'),
            Tab(text: 'Faculty'),
            Tab(text: 'HODs'),
            Tab(text: 'Roles'),
            Tab(text: 'Depts'),
          ],
        ),
      ),
      floatingActionButton: _buildFab(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: ErrorBanner(message: _error!, onRetry: _loadAll),
                )
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _buildRequestsTab(),
                    _buildStudentsTab(),
                    _buildFacultyTab(),
                    _buildHodsTab(),
                    _buildRolesTab(),
                    _buildDeptsTab(),
                  ],
                ),
    );
  }

  Widget _buildRequestsTab() {
    final filtered = _requests.where((r) {
      if (_reqStatus == 'pending' && !r.status.startsWith('pending_')) {
        return false;
      } else if (_reqStatus != 'all' &&
          _reqStatus != 'pending' &&
          r.status != _reqStatus) {
        return false;
      }
      if (_reqDept != 'all' && r.department != _reqDept) return false;
      if (_reqSearch.trim().isNotEmpty) {
        final q = _reqSearch.trim().toLowerCase();
        final hay =
            '${r.studentName} ${r.studentRegistrationNumber} ${r.reason} ${r.id} ${r.department}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    final deptCounts = <String, int>{};
    if (_stats.byDepartment.isNotEmpty) {
      deptCounts.addAll(_stats.byDepartment);
    } else {
      for (final r in _requests) {
        deptCounts[r.department] = (deptCounts[r.department] ?? 0) + 1;
      }
    }
    final maxDept = deptCounts.values.fold<int>(1, (a, b) => a > b ? a : b);

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.95,
            children: [
              StatCard(
                label: 'Total Requests',
                value: _requests.length,
                color: AppTheme.primary,
                icon: Icons.assignment_outlined,
              ),
              StatCard(
                label: 'Pending',
                value: _requests
                    .where((r) => r.status.startsWith('pending_'))
                    .length,
                color: AppTheme.pending,
                icon: Icons.schedule_rounded,
              ),
              StatCard(
                label: 'Approved',
                value: _requests.where((r) => r.status == 'approved').length,
                color: AppTheme.approved,
                icon: Icons.check_circle_outline_rounded,
              ),
              StatCard(
                label: 'Internships',
                value: _requests
                    .where((r) => r.requestType == 'internship')
                    .length,
                color: AppTheme.internship,
                icon: Icons.work_outline_rounded,
              ),
            ],
          ),
          if (deptCounts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Department Breakdown',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final entry in (deptCounts.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value))))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 56,
                              child: Text(
                                entry.key,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: LinearProgressIndicator(
                                  value: entry.value / maxDept,
                                  minHeight: 8,
                                  backgroundColor: const Color(0xFFEFF6FF),
                                  color: AppTheme.primaryBright,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 28,
                              child: Text(
                                '${entry.value}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _reqSearchCtrl,
            onChanged: (v) => setState(() => _reqSearch = v),
            decoration: InputDecoration(
              hintText: 'Search student, reg no, ID, or reason...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _reqSearch.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _reqSearchCtrl.clear();
                        setState(() => _reqSearch = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _reqStatus == 'all',
                  onSelected: (_) => setState(() => _reqStatus = 'all'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Pending'),
                  selected: _reqStatus == 'pending',
                  onSelected: (_) => setState(() => _reqStatus = 'pending'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Approved'),
                  selected: _reqStatus == 'approved',
                  onSelected: (_) => setState(() => _reqStatus = 'approved'),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Rejected'),
                  selected: _reqStatus == 'rejected',
                  onSelected: (_) => setState(() => _reqStatus = 'rejected'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All Depts'),
                  selected: _reqDept == 'all',
                  onSelected: (_) => setState(() => _reqDept = 'all'),
                ),
                for (final d in _departments) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(d.id),
                    selected: _reqDept == d.id,
                    onSelected: (_) => setState(() => _reqDept = d.id),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'No matching requests',
              message: 'Try adjusting your search or filter selections.',
            )
          else
            for (final req in filtered) ...[
              RequestCard(
                request: req,
                showStudent: true,
                onTap: () => _openAdminRequestDetail(req),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildStudentsTab() {
    final visible = _students.where((s) {
      if (_studentSearch.trim().isEmpty) return true;
      final q = _studentSearch.trim().toLowerCase();
      return '${s.name} ${s.registrationNumber} ${s.department} ${s.section}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
        children: [
          TextField(
            controller: _studentSearchCtrl,
            onChanged: (v) => setState(() => _studentSearch = v),
            decoration: const InputDecoration(
              hintText: 'Search students by name, reg no, or dept...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            const EmptyState(
              icon: Icons.school_outlined,
              title: 'No students found',
              message: 'Tap "+ Add Student" to register a student account.',
            )
          else
            for (final s in visible) ...[
              _AdminAccountCard(
                title: s.name,
                subtitle:
                    '${s.registrationNumber} · ${s.department} Sec ${s.section}',
                email: s.email,
                icon: Icons.school_outlined,
                onResetPassword: () => _openResetPasswordDialog(
                  role: 'student',
                  recordId: s.id,
                  displayName: s.name,
                ),
                onEdit: () => _openStudentForm(s),
                onDelete: () async {
                  if (await _confirmDelete(
                    'Delete Student?',
                    'Remove ${s.name} (${s.registrationNumber}) from the directory?',
                  )) {
                    if (!mounted) return;
                    try {
                      await context
                          .read<AuthController>()
                          .api
                          .adminDeleteStudent(s.id);
                      _snack('Student deleted.');
                      await _loadAll();
                    } catch (e) {
                      _snack(e.toString());
                    }
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildFacultyTab() {
    final visible = _faculty.where((f) {
      if (_facultySearch.trim().isEmpty) return true;
      final q = _facultySearch.trim().toLowerCase();
      return '${f.name} ${f.registrationNumber} ${f.department} ${f.assignedSection}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
        children: [
          TextField(
            controller: _facultySearchCtrl,
            onChanged: (v) => setState(() => _facultySearch = v),
            decoration: const InputDecoration(
              hintText: 'Search faculty by name, login ID, or dept...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            const EmptyState(
              icon: Icons.co_present_outlined,
              title: 'No faculty found',
              message: 'Tap "+ Add Faculty" to add a section advisor.',
            )
          else
            for (final f in visible) ...[
              _AdminAccountCard(
                title: f.name,
                subtitle:
                    '${f.registrationNumber} · ${f.department} Sec ${f.assignedSection}',
                email: f.email,
                icon: Icons.co_present_outlined,
                onResetPassword: () => _openResetPasswordDialog(
                  role: 'faculty',
                  recordId: f.id,
                  displayName: f.name,
                ),
                onEdit: () => _openFacultyForm(f),
                onDelete: () async {
                  if (await _confirmDelete(
                    'Delete Faculty?',
                    'Remove ${f.name} from the directory?',
                  )) {
                    if (!mounted) return;
                    try {
                      await context
                          .read<AuthController>()
                          .api
                          .adminDeleteFaculty(f.id);
                      _snack('Faculty deleted.');
                      await _loadAll();
                    } catch (e) {
                      _snack(e.toString());
                    }
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildHodsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
        children: [
          if (_hods.isEmpty)
            const EmptyState(
              icon: Icons.apartment_outlined,
              title: 'No HODs added',
              message: 'Tap "+ Add HOD" to assign a Department Head.',
            )
          else
            for (final h in _hods) ...[
              _AdminAccountCard(
                title: h.name,
                subtitle: '${h.registrationNumber} · Dept of ${h.department}',
                email: h.email,
                icon: Icons.apartment_outlined,
                onResetPassword: () => _openResetPasswordDialog(
                  role: 'hod',
                  recordId: h.id,
                  displayName: h.name,
                ),
                onEdit: () => _openHodForm(h),
                onDelete: () async {
                  if (await _confirmDelete(
                    'Delete HOD?',
                    'Remove ${h.name} (${h.department})?',
                  )) {
                    if (!mounted) return;
                    try {
                      await context
                          .read<AuthController>()
                          .api
                          .adminDeleteHod(h.id);
                      _snack('HOD deleted.');
                      await _loadAll();
                    } catch (e) {
                      _snack(e.toString());
                    }
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildRolesTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Principal Accounts',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openRoleAccountForm(role: 'principal'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Principal'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_principals.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No Principal accounts configured.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ),
            )
          else
            for (final p in _principals) ...[
              _AdminAccountCard(
                title: p.name,
                subtitle: 'Principal',
                email: p.email,
                icon: Icons.account_balance_outlined,
                onResetPassword: () => _openResetPasswordDialog(
                  role: 'principal',
                  recordId: p.id,
                  displayName: p.name,
                ),
                onDelete: () async {
                  if (await _confirmDelete(
                    'Delete Principal?',
                    'Remove ${p.name}?',
                  )) {
                    if (!mounted) return;
                    try {
                      await context
                          .read<AuthController>()
                          .api
                          .adminDeletePrincipal(p.id);
                      _snack('Principal account deleted.');
                      await _loadAll();
                    } catch (e) {
                      _snack(e.toString());
                    }
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Admin Accounts',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openRoleAccountForm(role: 'admin'),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Admin'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_admins.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No Admin accounts listed.',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
              ),
            )
          else
            for (final a in _admins) ...[
              _AdminAccountCard(
                title: a.name,
                subtitle: 'Administrator',
                email: a.email,
                icon: Icons.admin_panel_settings_outlined,
                onResetPassword: () => _openResetPasswordDialog(
                  role: 'admin',
                  recordId: a.id,
                  displayName: a.name,
                ),
                onDelete: () async {
                  if (await _confirmDelete(
                    'Delete Admin?',
                    'Remove ${a.name}?',
                  )) {
                    if (!mounted) return;
                    try {
                      await context
                          .read<AuthController>()
                          .api
                          .adminDeleteAdmin(a.id);
                      _snack('Admin account deleted.');
                      await _loadAll();
                    } catch (e) {
                      _snack(e.toString());
                    }
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildDeptsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
        children: [
          if (_departments.isEmpty)
            const EmptyState(
              icon: Icons.apartment_outlined,
              title: 'No departments configured',
              message: 'Tap "+ Add Dept" to add departments and sections.',
            )
          else
            for (final d in _departments) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        d.id,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Sections: ${d.sections.join(', ')}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit department',
                      onPressed: () => _openDepartmentForm(d),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                    ),
                    IconButton(
                      tooltip: 'Delete department',
                      onPressed: () async {
                        if (await _confirmDelete(
                          'Delete ${d.id}?',
                          'Remove ${d.name} from the college departments?',
                        )) {
                          if (!mounted) return;
                          try {
                            await context
                                .read<AuthController>()
                                .api
                                .adminDeleteDepartment(d.id);
                            _snack('Department deleted.');
                            await _loadAll();
                          } catch (e) {
                            _snack(e.toString());
                          }
                        }
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: AppTheme.rejected,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _AdminAccountCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String email;
  final IconData icon;
  final VoidCallback onResetPassword;
  final VoidCallback? onEdit;
  final VoidCallback onDelete;

  const _AdminAccountCard({
    required this.title,
    required this.subtitle,
    required this.email,
    required this.icon,
    required this.onResetPassword,
    this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFEFF6FF),
            child: Icon(icon, color: AppTheme.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (email.isNotEmpty)
                  Text(
                    email,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Actions',
            onSelected: (value) {
              if (value == 'password') {
                onResetPassword();
              } else if (value == 'edit') {
                onEdit?.call();
              } else if (value == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'password',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.lock_reset_rounded, size: 20),
                  title: Text('Reset Password'),
                ),
              ),
              if (onEdit != null)
                const PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.edit_outlined, size: 20),
                    title: Text('Edit Details'),
                  ),
                ),
              const PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppTheme.rejected,
                  ),
                  title: Text(
                    'Delete',
                    style: TextStyle(color: AppTheme.rejected),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminRequestDetailSheet extends StatefulWidget {
  final PermissionRequest request;

  const _AdminRequestDetailSheet({required this.request});

  @override
  State<_AdminRequestDetailSheet> createState() =>
      _AdminRequestDetailSheetState();
}

class _AdminRequestDetailSheetState extends State<_AdminRequestDetailSheet> {
  bool _deleting = false;
  String? _error;

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Request?'),
        content: const Text(
          'This permission request will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.rejected),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await context.read<AuthController>().api.deleteRequest(widget.request.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _deleting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
            Row(
              children: [
                RequestTypeBadge(type: req.requestType),
                const Spacer(),
                StatusBadge(request: req),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              req.reason,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  RequestMetaRow(
                    label: 'Student',
                    value:
                        '${req.studentName} (${req.studentRegistrationNumber})',
                  ),
                  RequestMetaRow(
                    label: 'Class',
                    value: '${req.department} · Section ${req.section}',
                  ),
                  RequestMetaRow(
                    label: 'Schedule',
                    value: req.formattedWindow,
                  ),
                  if (req.durationLabel.isNotEmpty)
                    RequestMetaRow(
                      label: 'Duration',
                      value: req.durationLabel,
                    ),
                  RequestMetaRow(
                    label: 'Request ID',
                    value: req.id,
                    copyable: true,
                  ),
                ],
              ),
            ),
            if (req.letterImageUrl.trim().isNotEmpty) ...[
              const SizedBox(height: 14),
              LetterImagePreviewCard(imageUrl: req.letterImageUrl),
            ],
            const SizedBox(height: 20),
            const Text(
              'Approval Timeline',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ApprovalStepper(request: req),
            if (_error != null) ...[
              const SizedBox(height: 12),
              ErrorBanner(message: _error!),
            ],
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: _deleting ? null : _confirmDelete,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.rejected,
                side: BorderSide(
                  color: AppTheme.rejected.withValues(alpha: 0.45),
                ),
              ),
              icon: _deleting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.rejected,
                      ),
                    )
                  : const Icon(Icons.delete_outline_rounded, size: 19),
              label: Text(_deleting ? 'Deleting...' : 'Delete Request'),
            ),
          ],
        ),
      ),
    );
  }
}
