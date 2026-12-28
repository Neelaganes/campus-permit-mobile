import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'student_home_screen.dart';

class ReviewerHomeScreen extends StatefulWidget {
  const ReviewerHomeScreen({super.key});

  @override
  State<ReviewerHomeScreen> createState() => _ReviewerHomeScreenState();
}

class _ReviewerHomeScreenState extends State<ReviewerHomeScreen> {
  List<PermissionRequest> _requests = const [];
  List<StudentRecord> _students = const [];
  List<FacultyRecord> _faculty = const [];
  RequestStats _stats = const RequestStats();

  bool _loading = true;
  String? _error;

  // Faculty filters
  bool _facultyPendingOnly = true;

  // HOD filters
  String _hodSection = 'all';
  String _hodType = 'all';
  String _hodSearch = '';
  bool _hodPendingOnly = false;
  final _hodSearchCtrl = TextEditingController();

  // Principal filters
  String _principalFilter = 'pending_principal';
  bool _principalOverview = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _hodSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthController>();
    final api = auth.api;
    final role = auth.profile?.role ?? 'faculty';

    try {
      if (role == 'faculty') {
        final results = await Future.wait([
          api.listRequests(),
          api.fetchFacultyStudents(),
          api.fetchStats(),
        ]);
        if (!mounted) return;
        setState(() {
          _requests = results[0] as List<PermissionRequest>;
          _students = results[1] as List<StudentRecord>;
          _stats = results[2] as RequestStats;
          _loading = false;
        });
      } else if (role == 'hod') {
        final results = await Future.wait([
          api.listRequests(),
          api.fetchHodStudents(),
          api.fetchHodFaculty(),
          api.fetchStats(),
        ]);
        if (!mounted) return;
        setState(() {
          _requests = results[0] as List<PermissionRequest>;
          _students = results[1] as List<StudentRecord>;
          _faculty = results[2] as List<FacultyRecord>;
          _stats = results[3] as RequestStats;
          _loading = false;
        });
      } else {
        // Principal: fetch all requests so both Internship tab & College Overview work smoothly
        final results = await Future.wait([
          api.listRequests(scope: 'all'),
          api.fetchStats(),
        ]);
        if (!mounted) return;
        setState(() {
          _requests = results[0] as List<PermissionRequest>;
          _stats = results[1] as RequestStats;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _toggleStudentCR(StudentRecord student) async {
    final api = context.read<AuthController>().api;
    final nextVal = !student.isCR;
    try {
      await api.facultySetStudentCR(studentId: student.id, isCR: nextVal);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextVal
                ? '${student.name} assigned as Class Representative (CR).'
                : '${student.name} removed from Class Representative (CR).',
          ),
        ),
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _openReviewSheet(PermissionRequest request) async {
    final role = context.read<AuthController>().profile?.role ?? 'faculty';
    final decision = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReviewDetailSheet(request: request, role: role),
    );
    if (decision != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            decision == 'approved' ? 'Request approved.' : 'Request rejected.',
          ),
        ),
      );
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final profile = auth.profile!;
    final role = profile.role;

    if (role == 'faculty') {
      return _buildFacultyScaffold(auth, profile);
    } else if (role == 'hod') {
      return _buildHodScaffold(auth, profile);
    } else {
      return _buildPrincipalScaffold(auth, profile);
    }
  }

  Widget _buildBadge(String text, {Color color = AppTheme.primary}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  // ---- FACULTY VIEW ----
  Widget _buildFacultyScaffold(AuthController auth, UserProfile profile) {
    final pendingList =
        _requests.where((r) => r.status == 'pending_faculty').toList();
    final visible = _facultyPendingOnly ? pendingList : _requests;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      profile.displayName.isNotEmpty
                          ? profile.displayName
                          : 'Faculty',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildBadge(
                    '${profile.department}-${profile.assignedSection}',
                  ),
                ],
              ),
              Text(
                'Faculty Advisor · ${profile.department} Section ${profile.assignedSection}',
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
              onPressed: _loading ? null : _loadData,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'Sign out',
              onPressed: auth.busy ? null : () => auth.signOut(),
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Requests (${pendingList.length})'),
              Tab(text: 'My Section (${_students.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                children: [
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 2.0,
                    children: [
                      StatCard(
                        label: 'Pending Review',
                        value: pendingList.length,
                        color: AppTheme.pending,
                        icon: Icons.pending_actions_rounded,
                      ),
                      StatCard(
                        label: 'Total Requests',
                        value: _requests.length,
                        color: AppTheme.primary,
                        icon: Icons.assignment_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ChoiceChip(
                        label: Text('Pending Review (${pendingList.length})'),
                        selected: _facultyPendingOnly,
                        onSelected: (_) =>
                            setState(() => _facultyPendingOnly = true),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('All (${_requests.length})'),
                        selected: !_facultyPendingOnly,
                        onSelected: (_) =>
                            setState(() => _facultyPendingOnly = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.infoBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.info.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      '${profile.department} Section ${profile.assignedSection} only · Status visible at every stage. Approved requests forward to your HOD.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) ...[
                    ErrorBanner(message: _error!, onRetry: _loadData),
                    const SizedBox(height: 12),
                  ],
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (visible.isEmpty)
                    EmptyState(
                      icon: Icons.task_alt_rounded,
                      title: _facultyPendingOnly
                          ? 'All caught up!'
                          : 'No requests yet',
                      message: _facultyPendingOnly
                          ? 'There are no pending permission requests waiting for your review.'
                          : 'Requests from students in ${profile.department}-${profile.assignedSection} will appear here.',
                    )
                  else
                    for (final req in visible) ...[
                      RequestCard(
                        request: req,
                        showStudent: true,
                        onTap: () => _openReviewSheet(req),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
            RefreshIndicator(
              onRefresh: _loadData,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _students.isEmpty
                      ? ListView(
                          children: const [
                            EmptyState(
                              icon: Icons.groups_outlined,
                              title: 'No students in section',
                              message:
                                  'Registered students assigned to your department and section will appear here.',
                            ),
                          ],
                        )
                      : ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Builder(
                              builder: (_) {
                                final crCount = _students
                                    .where((s) => s.isCR)
                                    .length;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppTheme.approvedBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.approved
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.verified_user_outlined,
                                        color: AppTheme.approved,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'Class Representatives: $crCount / 2 assigned. CRs can only view approved student names active at the current time.',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            for (final s in _students) ...[
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppTheme.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: s.isCR
                                        ? AppTheme.approved
                                            .withValues(alpha: 0.5)
                                        : AppTheme.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: s.isCR
                                            ? AppTheme.approvedBg
                                            : const Color(0xFFEFF6FF),
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        s.isCR
                                            ? Icons.verified_user_rounded
                                            : Icons.school_outlined,
                                        size: 20,
                                        color: s.isCR
                                            ? AppTheme.approved
                                            : AppTheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  s.name,
                                                  style: const TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppTheme.textPrimary,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              if (s.isCR) ...[
                                                const SizedBox(width: 6),
                                                _buildBadge(
                                                  'CR',
                                                  color: AppTheme.approved,
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${s.registrationNumber} · ${s.department}-${s.section}',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Builder(
                                      builder: (_) {
                                        final crCount = _students
                                            .where((st) => st.isCR)
                                            .length;
                                        final canAssign =
                                            s.isCR || crCount < 2;
                                        return TextButton(
                                          onPressed: canAssign
                                              ? () => _toggleStudentCR(s)
                                              : null,
                                          style: TextButton.styleFrom(
                                            foregroundColor: s.isCR
                                                ? AppTheme.rejected
                                                : AppTheme.primary,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                          ),
                                          child: Text(
                                            s.isCR ? 'Remove CR' : 'Assign CR',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- HOD VIEW ----
  Widget _buildHodScaffold(AuthController auth, UserProfile profile) {
    final deptMatches =
        auth.departments.where((d) => d.id == profile.department);
    final sectionSet = <String>{
      if (deptMatches.isNotEmpty) ...deptMatches.first.sections,
      ..._requests.map((r) => r.section).where((s) => s.isNotEmpty),
      ..._students.map((s) => s.section).where((s) => s.isNotEmpty),
    };
    final sections = sectionSet.toList()..sort();

    final pendingHodCount =
        _requests.where((r) => r.status == 'pending_hod').length;
    final internshipCount =
        _requests.where((r) => r.requestType == 'internship').length;
    final approvedCount =
        _requests.where((r) => r.status == 'approved').length;

    final filtered = _requests.where((r) {
      if (_hodPendingOnly && r.status != 'pending_hod') return false;
      if (_hodSection != 'all' && r.section != _hodSection) return false;
      if (_hodType != 'all' && r.requestType != _hodType) return false;
      if (_hodSearch.trim().isNotEmpty) {
        final q = _hodSearch.trim().toLowerCase();
        final hay =
            '${r.studentName} ${r.studentRegistrationNumber} ${r.reason} ${r.id}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      profile.displayName.isNotEmpty
                          ? profile.displayName
                          : 'HOD',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildBadge(profile.department, color: AppTheme.info),
                ],
              ),
              Text(
                'Head of Department · ${profile.department}',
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
              onPressed: _loading ? null : _loadData,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'Sign out',
              onPressed: auth.busy ? null : () => auth.signOut(),
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Requests ($pendingHodCount)'),
              Tab(text: 'Faculty (${_faculty.length})'),
              Tab(text: 'Students (${_students.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            RefreshIndicator(
              onRefresh: _loadData,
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
                        label: 'Pending HOD',
                        value: pendingHodCount,
                        color: AppTheme.info,
                        icon: Icons.hourglass_top_rounded,
                      ),
                      StatCard(
                        label: 'Internships',
                        value: internshipCount,
                        color: AppTheme.internship,
                        icon: Icons.work_outline_rounded,
                      ),
                      StatCard(
                        label: 'Approved',
                        value: approvedCount,
                        color: AppTheme.approved,
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      StatCard(
                        label: 'Total',
                        value: _requests.length,
                        color: AppTheme.primary,
                        icon: Icons.assignment_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _hodSearchCtrl,
                    onChanged: (v) => setState(() => _hodSearch = v),
                    decoration: InputDecoration(
                      hintText: 'Search by student, reg no, or reason...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _hodSearch.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _hodSearchCtrl.clear();
                                setState(() => _hodSearch = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Section filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('Pending HOD only'),
                          selected: _hodPendingOnly,
                          onSelected: (v) =>
                              setState(() => _hodPendingOnly = v),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('All Sections'),
                          selected: _hodSection == 'all',
                          onSelected: (_) =>
                              setState(() => _hodSection = 'all'),
                        ),
                        for (final sec in sections) ...[
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text('Sec $sec'),
                            selected: _hodSection == sec,
                            onSelected: (_) =>
                                setState(() => _hodSection = sec),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Type filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('All Types'),
                          selected: _hodType == 'all',
                          onSelected: (_) => setState(() => _hodType = 'all'),
                        ),
                        for (final t in kRequestTypes) ...[
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(requestTypeLabel(t)),
                            selected: _hodType == t,
                            onSelected: (_) => setState(() => _hodType = t),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.infoBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.info.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      '${profile.department} department-wide · Non-internship decisions are final; internships forward to Principal.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_error != null) ...[
                    ErrorBanner(message: _error!, onRetry: _loadData),
                    const SizedBox(height: 12),
                  ],
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (filtered.isEmpty)
                    const EmptyState(
                      icon: Icons.filter_alt_off_outlined,
                      title: 'No matching requests',
                      message:
                          'Adjust section, type, or search filters to view other department requests.',
                    )
                  else
                    for (final req in filtered) ...[
                      RequestCard(
                        request: req,
                        showStudent: true,
                        onTap: () => _openReviewSheet(req),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
            RefreshIndicator(
              onRefresh: _loadData,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _faculty.isEmpty
                      ? ListView(
                          children: const [
                            EmptyState(
                              icon: Icons.co_present_outlined,
                              title: 'No faculty listed',
                              message:
                                  'Faculty advisors assigned to your department will appear here.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _faculty.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final f = _faculty[i];
                            return _DirectoryTile(
                              title: f.name,
                              subtitle:
                                  '${f.registrationNumber} · Section ${f.assignedSection}',
                              trailing: f.email,
                              icon: Icons.co_present_outlined,
                            );
                          },
                        ),
            ),
            RefreshIndicator(
              onRefresh: _loadData,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _students.isEmpty
                      ? ListView(
                          children: const [
                            EmptyState(
                              icon: Icons.groups_outlined,
                              title: 'No students listed',
                              message:
                                  'Students in your department will appear here.',
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _students.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final s = _students[i];
                            return _DirectoryTile(
                              title: s.name,
                              subtitle:
                                  '${s.registrationNumber} · ${s.department}-${s.section}',
                              trailing: s.email,
                              icon: Icons.school_outlined,
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- PRINCIPAL VIEW ----
  Widget _buildPrincipalScaffold(AuthController auth, UserProfile profile) {
    final internships =
        _requests.where((r) => r.requestType == 'internship').toList();
    final pendingPrincipal =
        internships.where((r) => r.status == 'pending_principal').toList();
    final approvedInt =
        internships.where((r) => r.status == 'approved').toList();
    final rejectedInt =
        internships.where((r) => r.status == 'rejected').toList();

    List<PermissionRequest> visibleInternships;
    switch (_principalFilter) {
      case 'pending_principal':
        visibleInternships = pendingPrincipal;
        break;
      case 'approved':
        visibleInternships = approvedInt;
        break;
      case 'rejected':
        visibleInternships = rejectedInt;
        break;
      default:
        visibleInternships = internships;
    }

    final deptCounts = <String, int>{};
    if (_stats.byDepartment.isNotEmpty) {
      deptCounts.addAll(_stats.byDepartment);
    } else {
      for (final r in _requests) {
        deptCounts[r.department] = (deptCounts[r.department] ?? 0) + 1;
      }
    }
    final maxDept = deptCounts.values.fold<int>(1, (a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    profile.displayName.isNotEmpty
                        ? profile.displayName
                        : 'Principal',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                _buildBadge('Principal', color: AppTheme.internship),
              ],
            ),
            const Text(
              'Internship Approvals & College Overview',
              style: TextStyle(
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
            onPressed: _loading ? null : _loadData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: auth.busy ? null : () => auth.signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: [
            // Mode toggle: Internships vs College Overview
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.work_outline_rounded, size: 18),
                  label: Text('Internships (${pendingPrincipal.length})'),
                ),
                const ButtonSegment(
                  value: true,
                  icon: Icon(Icons.bar_chart_rounded, size: 18),
                  label: Text('College Overview'),
                ),
              ],
              selected: {_principalOverview},
              onSelectionChanged: (sel) =>
                  setState(() => _principalOverview = sel.first),
            ),
            const SizedBox(height: 14),

            if (_error != null) ...[
              ErrorBanner(message: _error!, onRetry: _loadData),
              const SizedBox(height: 12),
            ],

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!_principalOverview) ...[
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.95,
                children: [
                  StatCard(
                    label: 'Pending Principal',
                    value: pendingPrincipal.length,
                    color: AppTheme.internship,
                    icon: Icons.account_balance_rounded,
                  ),
                  StatCard(
                    label: 'Approved',
                    value: approvedInt.length,
                    color: AppTheme.approved,
                    icon: Icons.check_circle_outline_rounded,
                  ),
                  StatCard(
                    label: 'Rejected',
                    value: rejectedInt.length,
                    color: AppTheme.rejected,
                    icon: Icons.cancel_outlined,
                  ),
                  StatCard(
                    label: 'All Internships',
                    value: internships.length,
                    color: AppTheme.primary,
                    icon: Icons.work_history_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label:
                          Text('Pending Principal (${pendingPrincipal.length})'),
                      selected: _principalFilter == 'pending_principal',
                      onSelected: (_) => setState(
                        () => _principalFilter = 'pending_principal',
                      ),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Approved (${approvedInt.length})'),
                      selected: _principalFilter == 'approved',
                      onSelected: (_) =>
                          setState(() => _principalFilter = 'approved'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('Rejected (${rejectedInt.length})'),
                      selected: _principalFilter == 'rejected',
                      onSelected: (_) =>
                          setState(() => _principalFilter = 'rejected'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('All Internships (${internships.length})'),
                      selected: _principalFilter == 'all',
                      onSelected: (_) =>
                          setState(() => _principalFilter = 'all'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (visibleInternships.isEmpty)
                const EmptyState(
                  icon: Icons.work_off_outlined,
                  title: 'No internship requests here',
                  message:
                      'Internship attendance permissions approved by Faculty and HOD appear here for final approval.',
                )
              else
                for (final req in visibleInternships) ...[
                  RequestCard(
                    request: req,
                    showStudent: true,
                    onTap: () => _openReviewSheet(req),
                  ),
                  const SizedBox(height: 10),
                ],
            ] else ...[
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
                    value:
                        _requests.where((r) => r.status == 'approved').length,
                    color: AppTheme.approved,
                    icon: Icons.check_circle_outline_rounded,
                  ),
                  StatCard(
                    label: 'Rejected',
                    value:
                        _requests.where((r) => r.status == 'rejected').length,
                    color: AppTheme.rejected,
                    icon: Icons.cancel_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Requests by Department',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (deptCounts.isEmpty)
                        const Text(
                          'No department data yet.',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 13,
                          ),
                        )
                      else
                        for (final entry in (deptCounts.entries.toList()
                          ..sort((a, b) => b.value.compareTo(a.value)))) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 58,
                                  child: Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: entry.value / maxDept,
                                      minHeight: 10,
                                      backgroundColor: const Color(0xFFEFF6FF),
                                      color: AppTheme.primaryBright,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 30,
                                  child: Text(
                                    '${entry.value}',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Recent College Requests',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final req in _requests.take(25)) ...[
                RequestCard(
                  request: req,
                  showStudent: true,
                  onTap: () => _openReviewSheet(req),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _DirectoryTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String trailing;
  final IconData icon;

  const _DirectoryTile({
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.icon,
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
                if (trailing.isNotEmpty && !trailing.endsWith('@campuspermit.app'))
                  Text(
                    trailing,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textMuted,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewDetailSheet extends StatefulWidget {
  final PermissionRequest request;
  final String role;

  const _ReviewDetailSheet({required this.request, required this.role});

  @override
  State<_ReviewDetailSheet> createState() => _ReviewDetailSheetState();
}

class _ReviewDetailSheetState extends State<_ReviewDetailSheet> {
  final _remarksCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  bool get _canReview {
    final status = widget.request.status;
    return (widget.role == 'faculty' && status == 'pending_faculty') ||
        (widget.role == 'hod' && status == 'pending_hod') ||
        (widget.role == 'principal' && status == 'pending_principal');
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitDecision(String decision) async {
    final remarks = _remarksCtrl.text.trim();
    if (decision == 'rejected' && remarks.isEmpty) {
      const msg = 'Remarks are required when rejecting a request.';
      setState(() => _error = msg);
      await showValidationPopup(
        context,
        title: 'Remarks Required',
        issues: const [msg],
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await context.read<AuthController>().api.reviewRequest(
            requestId: widget.request.id,
            decision: decision,
            remarks: remarks,
          );
      if (!mounted) return;
      Navigator.of(context).pop(decision);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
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
              if (_canReview) ...[
                const SizedBox(height: 20),
                const Divider(color: AppTheme.border),
                const SizedBox(height: 14),
                const Text(
                  'Your Decision',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _remarksCtrl,
                  enabled: !_submitting,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (required to reject)',
                    hintText: 'Add a note for the student or next approver...',
                    alignLabelWithHint: true,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  ErrorBanner(message: _error!),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _submitting
                            ? null
                            : () => _submitDecision('rejected'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.rejected,
                          side: BorderSide(
                            color: AppTheme.rejected.withValues(alpha: 0.5),
                          ),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _submitting
                            ? null
                            : () => _submitDecision('approved'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.approved,
                        ),
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded, size: 18),
                        label: Text(
                          widget.role == 'faculty'
                              ? 'Approve → HOD'
                              : (widget.role == 'hod' && req.requiresPrincipal)
                                  ? 'Approve → Principal'
                                  : 'Approve (Final)',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
