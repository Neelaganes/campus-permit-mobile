import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'new_request_sheet.dart';

/// Shared preview card for a student's uploaded written permission letter.
/// Passes the signed-in Firebase ID token automatically for private uploaded
/// letters served from `/api/letters/...`.
class LetterImagePreviewCard extends StatelessWidget {
  final String imageUrl;

  const LetterImagePreviewCard({super.key, required this.imageUrl});

  bool get _needsAuth => imageUrl.contains('/api/letters/');

  Future<Map<String, String>?> _authHeaders() async {
    if (!_needsAuth) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final token = await user.getIdToken();
    return {'Authorization': 'Bearer $token'};
  }

  void _openFullscreen(BuildContext context, Map<String, String>? headers) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 5.0,
                child: Image.network(
                  imageUrl,
                  headers: headers,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Could not load permission letter image.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          imageUrl,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Written Permission Letter',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            const Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Text(
                  'Pinch or drag to zoom',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) return const SizedBox.shrink();

    return FutureBuilder<Map<String, String>?>(
      future: _authHeaders(),
      builder: (context, snap) {
        if (_needsAuth && snap.connectionState == ConnectionState.waiting) {
          return Container(
            height: 120,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            alignment: Alignment.center,
            child: const CircularProgressIndicator(strokeWidth: 2.5),
          );
        }
        final headers = snap.data;
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.description_outlined,
                      size: 18,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Written Permission Letter',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _openFullscreen(context, headers),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(Icons.fullscreen_rounded, size: 17),
                      label: const Text('Zoom', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => _openFullscreen(context, headers),
                child: SizedBox(
                  height: 190,
                  width: double.infinity,
                  child: Image.network(
                    trimmed,
                    headers: headers,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        color: const Color(0xFFF1F5F9),
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(strokeWidth: 2.5),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: const Color(0xFFF1F5F9),
                      padding: const EdgeInsets.all(14),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.broken_image_outlined,
                            color: AppTheme.textMuted,
                            size: 28,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Unable to preview image',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            trimmed,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.textMuted,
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
      },
    );
  }
}

/// Reusable detail key/value row used in request detail bottom sheets.
class RequestMetaRow extends StatelessWidget {
  final String label;
  final String value;
  final bool copyable;

  const RequestMetaRow({
    super.key,
    required this.label,
    required this.value,
    this.copyable = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (copyable)
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$label copied to clipboard.')),
                );
              },
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(
                  Icons.copy_rounded,
                  size: 15,
                  color: AppTheme.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  List<PermissionRequest> _requests = const [];
  List<CrApprovedEntry> _crApproved = const [];
  int _crUpcomingCount = 0;
  String _filter = 'all'; // all | pending | approved | rejected | internship
  bool _loading = true;
  bool _loadingCr = false;
  String? _error;
  String? _crError;

  @override
  void initState() {
    super.initState();
    _loadRequests();
    if (context.read<AuthController>().profile?.isCR == true) {
      _loadCrApproved();
    }
  }

  Future<void> _loadRequests() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<AuthController>().api;
      final list = await api.listRequests();
      if (!mounted) return;
      setState(() {
        _requests = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadCrApproved() async {
    setState(() {
      _loadingCr = true;
      _crError = null;
    });
    try {
      final api = context.read<AuthController>().api;
      final snap = await api.fetchCrApprovedNow();
      if (!mounted) return;
      setState(() {
        _crApproved = snap.entries;
        _crUpcomingCount = snap.upcomingCount;
        _loadingCr = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _crError = e.toString();
        _loadingCr = false;
      });
    }
  }

  Future<void> _refreshAll(bool isCR) async {
    await Future.wait([
      _loadRequests(),
      if (isCR) _loadCrApproved(),
    ]);
  }

  int get _pendingCount =>
      _requests.where((r) => r.status.startsWith('pending_')).length;
  int get _approvedCount =>
      _requests.where((r) => r.status == 'approved').length;
  int get _rejectedCount =>
      _requests.where((r) => r.status == 'rejected').length;

  List<PermissionRequest> get _filteredRequests {
    switch (_filter) {
      case 'pending':
        return _requests.where((r) => r.status.startsWith('pending_')).toList();
      case 'approved':
        return _requests.where((r) => r.status == 'approved').toList();
      case 'rejected':
        return _requests.where((r) => r.status == 'rejected').toList();
      case 'internship':
        return _requests.where((r) => r.requestType == 'internship').toList();
      default:
        return _requests;
    }
  }

  Future<void> _openNewRequest() async {
    final created = await showModalBottomSheet<PermissionRequest>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const NewRequestSheet(),
    );
    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permission request submitted for Faculty review.'),
        ),
      );
      await _loadRequests();
    }
  }

  Future<void> _openRequestDetail(PermissionRequest request) async {
    final withdrew = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _StudentRequestDetailSheet(request: request),
    );
    if (withdrew == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request withdrawn.')),
      );
      await _loadRequests();
    }
  }

  Widget _buildMyRequestsView() {
    final visible = _filteredRequests;
    return RefreshIndicator(
      onRefresh: _loadRequests,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          // KPI summary cards
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.9,
            children: [
              StatCard(
                label: 'Total',
                value: _requests.length,
                color: AppTheme.primary,
                icon: Icons.assignment_outlined,
              ),
              StatCard(
                label: 'Pending',
                value: _pendingCount,
                color: AppTheme.pending,
                icon: Icons.schedule_rounded,
              ),
              StatCard(
                label: 'Approved',
                value: _approvedCount,
                color: AppTheme.approved,
                icon: Icons.check_circle_outline_rounded,
              ),
              StatCard(
                label: 'Rejected',
                value: _rejectedCount,
                color: AppTheme.rejected,
                icon: Icons.cancel_outlined,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Status filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _filter == 'all',
                  onTap: () => setState(() => _filter = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Pending',
                  selected: _filter == 'pending',
                  onTap: () => setState(() => _filter = 'pending'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Approved',
                  selected: _filter == 'approved',
                  onTap: () => setState(() => _filter = 'approved'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Rejected',
                  selected: _filter == 'rejected',
                  onTap: () => setState(() => _filter = 'rejected'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Internships',
                  selected: _filter == 'internship',
                  onTap: () => setState(() => _filter = 'internship'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 15,
                color: AppTheme.textMuted,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Showing your active & upcoming requests',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_error != null) ...[
            ErrorBanner(message: _error!, onRetry: _loadRequests),
            const SizedBox(height: 12),
          ],

          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (visible.isEmpty)
            EmptyState(
              icon: Icons.inbox_outlined,
              title: _filter == 'all'
                  ? 'No permission requests yet'
                  : 'No matching requests',
              message: _filter == 'all'
                  ? 'Tap "+ New Request" below to request attendance permission for an event, hackathon, or internship.'
                  : 'Try selecting another status filter or pull down to refresh.',
            )
          else
            for (final req in visible) ...[
              RequestCard(
                request: req,
                onTap: () => _openRequestDetail(req),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildCrLiveView(UserProfile profile) {
    return RefreshIndicator(
      onRefresh: _loadCrApproved,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.approvedBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppTheme.approved.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  color: AppTheme.approved,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${profile.department}-${profile.section} · Approved Right Now',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Only currently active approved permissions are shown (names & time window only).',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.approved,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_crApproved.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_crApproved.isNotEmpty) ...[
            OutlinedButton.icon(
              onPressed: () {
                final lines = <String>[
                  '${profile.department}-${profile.section} Approved Students (Right Now):',
                  for (var i = 0; i < _crApproved.length; i++)
                    '${i + 1}. ${_crApproved[i].studentName} (${_crApproved[i].studentRegistrationNumber}) — ${requestTypeLabel(_crApproved[i].requestType)} [${_crApproved[i].formattedWindow}]',
                ];
                Clipboard.setData(ClipboardData(text: lines.join('\n')));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Approved student list copied to share with teacher.'),
                  ),
                );
              },
              icon: const Icon(Icons.copy_all_rounded, size: 18),
              label: const Text('Copy List for Teacher'),
            ),
            const SizedBox(height: 12),
          ],
          if (_crError != null) ...[
            ErrorBanner(message: _crError!, onRetry: _loadCrApproved),
            const SizedBox(height: 12),
          ],
          if (_loadingCr)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_crApproved.isEmpty)
            EmptyState(
              icon: Icons.event_available_outlined,
              title: 'No approved absences right now',
              message: _crUpcomingCount > 0
                  ? 'There ${_crUpcomingCount == 1 ? "is" : "are"} $_crUpcomingCount approved permission${_crUpcomingCount == 1 ? "" : "s"} in ${profile.department}-${profile.section} scheduled for a later time. Only permissions active at this exact moment appear here.'
                  : 'Students from ${profile.department}-${profile.section} with an approved permission active at this moment will appear here.',
            )
          else
            for (final item in _crApproved) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.approved.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.approvedBg,
                      child: Text(
                        item.studentName.isNotEmpty
                            ? item.studentName[0].toUpperCase()
                            : 'S',
                        style: const TextStyle(
                          color: AppTheme.approved,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.studentName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.studentRegistrationNumber,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              RequestTypeBadge(type: item.requestType),
                              Text(
                                item.formattedWindow,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppTheme.approved,
                      size: 20,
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

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final profile = auth.profile!;
    final isCR = profile.isCR;

    final titleWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                profile.displayName.isNotEmpty ? profile.displayName : 'Student',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isCR) ...[
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.approvedBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.approved.withValues(alpha: 0.35),
                  ),
                ),
                child: const Text(
                  'CR',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.approved,
                  ),
                ),
              ),
            ],
          ],
        ),
        Text(
          '${profile.registrationNumber} · ${profile.department} Sec ${profile.section}',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppTheme.textSecondary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final actions = [
      IconButton(
        tooltip: 'Refresh',
        onPressed: (_loading || _loadingCr) ? null : () => _refreshAll(isCR),
        icon: const Icon(Icons.refresh_rounded),
      ),
      IconButton(
        tooltip: 'Sign out',
        onPressed: auth.busy ? null : () => auth.signOut(),
        icon: const Icon(Icons.logout_rounded),
      ),
    ];

    final fab = FloatingActionButton.extended(
      onPressed: _openNewRequest,
      backgroundColor: AppTheme.primary,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add_rounded),
      label: const Text(
        'New Request',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );

    if (!isCR) {
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 16,
          title: titleWidget,
          actions: actions,
        ),
        floatingActionButton: fab,
        body: _buildMyRequestsView(),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 16,
          title: titleWidget,
          actions: actions,
          bottom: TabBar(
            tabs: [
              const Tab(text: 'My Requests'),
              Tab(text: 'Class CR (${_crApproved.length})'),
            ],
          ),
        ),
        floatingActionButton: fab,
        body: TabBarView(
          children: [
            _buildMyRequestsView(),
            _buildCrLiveView(profile),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      labelStyle: TextStyle(
        color: selected ? AppTheme.primary : AppTheme.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
    );
  }
}

class _StudentRequestDetailSheet extends StatefulWidget {
  final PermissionRequest request;

  const _StudentRequestDetailSheet({required this.request});

  @override
  State<_StudentRequestDetailSheet> createState() =>
      _StudentRequestDetailSheetState();
}

class _StudentRequestDetailSheetState
    extends State<_StudentRequestDetailSheet> {
  bool _withdrawing = false;
  String? _error;

  Future<void> _confirmWithdraw() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Withdraw Request?'),
        content: const Text(
          'This permission request will be permanently withdrawn before Faculty review.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.rejected),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _withdrawing = true;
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
        _withdrawing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final req = widget.request;
    final canWithdraw = req.status == 'pending_faculty';

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.94,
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
                    label: 'Request ID',
                    value: req.id,
                    copyable: true,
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
                    label: 'Submitted',
                    value: formatIsoShort(req.createdAt),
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
            if (canWithdraw) ...[
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: _withdrawing ? null : _confirmWithdraw,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.rejected,
                  side: BorderSide(
                    color: AppTheme.rejected.withValues(alpha: 0.45),
                  ),
                ),
                icon: _withdrawing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.rejected,
                        ),
                      )
                    : const Icon(Icons.delete_outline_rounded, size: 19),
                label: Text(
                  _withdrawing ? 'Withdrawing...' : 'Withdraw Request',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
