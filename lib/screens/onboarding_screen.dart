import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/auth_controller.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/common_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  final _regCtrl = TextEditingController();
  String? _selectedDept;
  String? _selectedSection;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthController>();
    _nameCtrl = TextEditingController(text: auth.pendingName);
    if (auth.departments.isNotEmpty) {
      _selectedDept = auth.departments.first.id;
      _selectedSection = auth.departments.first.sections.first;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _regCtrl.dispose();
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
    if (!valid || issues.isNotEmpty) {
      await showValidationPopup(
        context,
        title: 'Check Profile Details',
        issues: issues,
      );
      return;
    }
    await context.read<AuthController>().registerStudent(
          registrationNumber: _regCtrl.text,
          name: _nameCtrl.text,
          department: _selectedDept!,
          section: _selectedSection!,
        );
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
        actions: [
          TextButton.icon(
            onPressed: auth.busy ? null : () => auth.signOut(),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.infoBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.cardBorderBlue.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded,
                              color: AppTheme.info),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Signed in as ${auth.pendingEmail}.\nStudents can register below. Faculty, HOD, and Principal accounts are activated by your College Admin.',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Student Registration',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _regCtrl,
                              inputFormatters: [
                                FilteringTextInputFormatter.deny(RegExp(r'\s')),
                              ],
                              textCapitalization: TextCapitalization.characters,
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
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _nameCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                hintText: 'Enter your full name',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              validator: (v) =>
                                  Validators.validatePersonName(v),
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedDept,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Department',
                                prefixIcon:
                                    Icon(Icons.apartment_rounded),
                              ),
                              items: auth.departments
                                  .map(
                                    (d) => DropdownMenuItem(
                                      value: d.id,
                                      child: Text('${d.id} — ${d.name}',
                                          overflow: TextOverflow.ellipsis),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val == null) return;
                                setState(() {
                                  _selectedDept = val;
                                  final secs = _sectionsFor(auth, val);
                                  _selectedSection = secs.first;
                                });
                              },
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              key: ValueKey('onboard_sec_$_selectedDept'),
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
                              onChanged: (val) =>
                                  setState(() => _selectedSection = val),
                            ),
                            if (auth.errorMessage != null) ...[
                              const SizedBox(height: 14),
                              ErrorBanner(message: auth.errorMessage!),
                            ],
                            const SizedBox(height: 20),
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
                                  : const Text('Create Student Profile'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextButton.icon(
                      onPressed: auth.busy ? null : () => auth.refreshProfile(),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text(
                        'Already added by Admin? Refresh access',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
