import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final PermissionRequest request;

  const StatusBadge({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    Color fg;
    Color bg;
    IconData icon;

    switch (request.status) {
      case 'approved':
        fg = AppTheme.approved;
        bg = AppTheme.approvedBg;
        icon = Icons.check_circle_rounded;
        break;
      case 'rejected':
        fg = AppTheme.rejected;
        bg = AppTheme.rejectedBg;
        icon = Icons.cancel_rounded;
        break;
      case 'pending_principal':
        fg = AppTheme.internship;
        bg = AppTheme.internshipBg;
        icon = Icons.account_balance_rounded;
        break;
      case 'pending_hod':
        fg = AppTheme.info;
        bg = AppTheme.infoBg;
        icon = Icons.hourglass_top_rounded;
        break;
      default:
        fg = AppTheme.pending;
        bg = AppTheme.pendingBg;
        icon = Icons.schedule_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            request.statusLabel,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class RequestTypeBadge extends StatelessWidget {
  final String type;

  const RequestTypeBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final isInternship = type == 'internship';
    final fg = isInternship ? AppTheme.internship : AppTheme.primary;
    final bg = isInternship ? AppTheme.internshipBg : const Color(0xFFEFF6FF);

    IconData icon;
    switch (type) {
      case 'internship':
        icon = Icons.work_outline_rounded;
        break;
      case 'hackathon':
        icon = Icons.code_rounded;
        break;
      case 'sports':
        icon = Icons.sports_soccer_rounded;
        break;
      case 'cultural':
        icon = Icons.theater_comedy_outlined;
        break;
      default:
        icon = Icons.event_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            requestTypeLabel(type),
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.color,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const Spacer(),
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class ApprovalStepper extends StatelessWidget {
  final PermissionRequest request;

  const ApprovalStepper({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    final steps = <_StepInfo>[
      _StepInfo(
        title: 'Submitted by Student',
        subtitle:
            '${request.studentName} (${request.studentRegistrationNumber})',
        timestamp: formatIsoShort(request.createdAt),
        state: _StepState.done,
      ),
      _stepFromReview(
        title: 'Faculty Review',
        review: request.facultyReview,
        isCurrent: request.status == 'pending_faculty',
        waitingLabel: 'Awaiting assigned section faculty',
      ),
      _stepFromReview(
        title: 'HOD Approval',
        review: request.hodReview,
        isCurrent: request.status == 'pending_hod',
        waitingLabel: request.facultyReview?.decision == 'rejected'
            ? 'Stopped at Faculty review'
            : 'Department Head approval',
      ),
      if (request.requiresPrincipal)
        _stepFromReview(
          title: 'Principal Approval',
          review: request.principalReview,
          isCurrent: request.status == 'pending_principal',
          waitingLabel: request.status == 'rejected'
              ? 'Stopped earlier in workflow'
              : 'Required for internship attendance',
        ),
    ];

    return Column(
      children: [
        for (int i = 0; i < steps.length; i++)
          _StepRow(info: steps[i], isLast: i == steps.length - 1),
      ],
    );
  }

  _StepInfo _stepFromReview({
    required String title,
    required ReviewEntry? review,
    required bool isCurrent,
    required String waitingLabel,
  }) {
    if (review != null) {
      final approved = review.decision == 'approved';
      return _StepInfo(
        title: '$title · ${approved ? "Approved" : "Rejected"}',
        subtitle: review.reviewerName.isNotEmpty
            ? review.reviewerName
            : (approved ? 'Approved' : 'Rejected'),
        remarks: review.remarks,
        timestamp: formatIsoShort(review.reviewedAt),
        state: approved ? _StepState.done : _StepState.rejected,
      );
    }
    return _StepInfo(
      title: title,
      subtitle: waitingLabel,
      state: isCurrent ? _StepState.active : _StepState.upcoming,
    );
  }
}

enum _StepState { done, active, upcoming, rejected }

class _StepInfo {
  final String title;
  final String subtitle;
  final String remarks;
  final String timestamp;
  final _StepState state;

  const _StepInfo({
    required this.title,
    required this.subtitle,
    this.remarks = '',
    this.timestamp = '',
    required this.state,
  });
}

class _StepRow extends StatelessWidget {
  final _StepInfo info;
  final bool isLast;

  const _StepRow({required this.info, required this.isLast});

  @override
  Widget build(BuildContext context) {
    Color dotColor;
    IconData icon;
    switch (info.state) {
      case _StepState.done:
        dotColor = AppTheme.approved;
        icon = Icons.check_rounded;
        break;
      case _StepState.rejected:
        dotColor = AppTheme.rejected;
        icon = Icons.close_rounded;
        break;
      case _StepState.active:
        dotColor = AppTheme.primaryBright;
        icon = Icons.schedule_rounded;
        break;
      case _StepState.upcoming:
        dotColor = AppTheme.border;
        icon = Icons.circle_outlined;
        break;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: info.state == _StepState.upcoming
                      ? AppTheme.surface
                      : dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: dotColor,
                    width: info.state == _StepState.upcoming ? 2 : 0,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 14,
                  color: info.state == _StepState.upcoming
                      ? AppTheme.textMuted
                      : Colors.white,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: info.state == _StepState.done
                        ? AppTheme.approved.withValues(alpha: 0.4)
                        : AppTheme.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          info.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: info.state == _StepState.upcoming
                                ? AppTheme.textMuted
                                : AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      if (info.timestamp.isNotEmpty)
                        Text(
                          info.timestamp,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info.subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  if (info.remarks.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Text(
                        '"${info.remarks}"',
                        style: const TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RequestCard extends StatelessWidget {
  final PermissionRequest request;
  final bool showStudent;
  final VoidCallback onTap;

  const RequestCard({
    super.key,
    required this.request,
    this.showStudent = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: request.requiresPrincipal
                  ? AppTheme.internship.withValues(alpha: 0.35)
                  : AppTheme.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RequestTypeBadge(type: request.requestType),
                  const SizedBox(width: 8),
                  Text(
                    '#${request.shortId}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const Spacer(),
                  StatusBadge(request: request),
                ],
              ),
              if (showStudent) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: const Color(0xFFE0E7FF),
                      child: Text(
                        request.studentName.isNotEmpty
                            ? request.studentName[0].toUpperCase()
                            : 'S',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${request.studentName} · ${request.studentRegistrationNumber}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${request.department}-${request.section}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Text(
                request.reason,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 13.5, color: AppTheme.textMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      request.formattedWindow,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (request.letterImageUrl.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.infoBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.attachment_rounded,
                              size: 12, color: AppTheme.info),
                          SizedBox(width: 3),
                          Text(
                            'Letter',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.info,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (request.durationLabel.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        request.durationLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: AppTheme.primary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorBanner({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.rejectedBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.rejected.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppTheme.rejected, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.rejected,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
