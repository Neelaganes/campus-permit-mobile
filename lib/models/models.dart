import 'package:intl/intl.dart';

class UserProfile {
  final String uid;
  final String email;
  final String displayName;
  final String role; // student | faculty | hod | principal | admin
  final String registrationNumber;
  final String department;
  final String section;
  final String assignedSection;
  final bool isCR;
  final String recordId;

  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    this.registrationNumber = '',
    this.department = '',
    this.section = '',
    this.assignedSection = '',
    this.isCR = false,
    this.recordId = '',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        uid: (json['uid'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        displayName: (json['displayName'] ?? '').toString(),
        role: (json['role'] ?? 'student').toString(),
        registrationNumber: (json['registrationNumber'] ?? '').toString(),
        department: (json['department'] ?? '').toString(),
        section: (json['section'] ?? '').toString(),
        assignedSection: (json['assignedSection'] ?? '').toString(),
        isCR: json['isCR'] == true,
        recordId: (json['recordId'] ?? '').toString(),
      );

  String get roleLabel {
    switch (role) {
      case 'student':
        return 'Student';
      case 'faculty':
        return 'Faculty';
      case 'hod':
        return 'HOD';
      case 'principal':
        return 'Principal';
      case 'admin':
        return 'Admin';
      default:
        return role;
    }
  }

  String get subtitle {
    switch (role) {
      case 'student':
        return '$registrationNumber · $department Sec $section';
      case 'faculty':
        return '$registrationNumber · $department Sec $assignedSection';
      case 'hod':
        return '$registrationNumber · Dept of $department';
      case 'principal':
        return 'Internship & Attendance Oversight';
      case 'admin':
        return 'College Directory & System Admin';
      default:
        return email;
    }
  }
}

class DepartmentConfig {
  final String id;
  final String name;
  final List<String> sections;

  const DepartmentConfig({
    required this.id,
    required this.name,
    required this.sections,
  });

  factory DepartmentConfig.fromJson(Map<String, dynamic> json) {
    final raw = json['sections'];
    final list = raw is List
        ? raw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : <String>['A'];
    return DepartmentConfig(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      sections: list.isEmpty ? ['A'] : list,
    );
  }
}

class ReviewEntry {
  final String decision;
  final String reviewerUid;
  final String reviewerName;
  final String reviewerRegNo;
  final String remarks;
  final String reviewedAt;

  const ReviewEntry({
    required this.decision,
    required this.reviewerUid,
    required this.reviewerName,
    required this.reviewerRegNo,
    required this.remarks,
    required this.reviewedAt,
  });

  factory ReviewEntry.fromJson(Map<String, dynamic> json) => ReviewEntry(
        decision: (json['decision'] ?? '').toString(),
        reviewerUid: (json['reviewerUid'] ?? '').toString(),
        reviewerName: (json['reviewerName'] ?? '').toString(),
        reviewerRegNo: (json['reviewerRegNo'] ?? '').toString(),
        remarks: (json['remarks'] ?? '').toString(),
        reviewedAt: (json['reviewedAt'] ?? '').toString(),
      );
}

class PermissionRequest {
  final String id;
  final String studentId;
  final String studentUid;
  final String studentRegistrationNumber;
  final String studentName;
  final String department;
  final String section;
  final String requestType;
  final bool requiresPrincipal;
  final String startDateTime;
  final String endDateTime;
  final String reason;
  final String letterImageUrl;
  final String status;
  final String currentStage;
  final String rejectedBy;
  final ReviewEntry? facultyReview;
  final ReviewEntry? hodReview;
  final ReviewEntry? principalReview;
  final String createdAt;
  final String updatedAt;

  const PermissionRequest({
    required this.id,
    required this.studentId,
    required this.studentUid,
    required this.studentRegistrationNumber,
    required this.studentName,
    required this.department,
    required this.section,
    required this.requestType,
    required this.requiresPrincipal,
    required this.startDateTime,
    required this.endDateTime,
    required this.reason,
    this.letterImageUrl = '',
    required this.status,
    required this.currentStage,
    required this.rejectedBy,
    this.facultyReview,
    this.hodReview,
    this.principalReview,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PermissionRequest.fromJson(Map<String, dynamic> json) {
    ReviewEntry? parseReview(dynamic val) {
      if (val is Map<String, dynamic>) {
        return ReviewEntry.fromJson(val);
      }
      return null;
    }

    return PermissionRequest(
      id: (json['id'] ?? '').toString(),
      studentId: (json['studentId'] ?? '').toString(),
      studentUid: (json['studentUid'] ?? '').toString(),
      studentRegistrationNumber:
          (json['studentRegistrationNumber'] ?? '').toString(),
      studentName: (json['studentName'] ?? '').toString(),
      department: (json['department'] ?? '').toString(),
      section: (json['section'] ?? '').toString(),
      requestType: (json['requestType'] ?? 'event').toString(),
      requiresPrincipal: json['requiresPrincipal'] == true,
      startDateTime: (json['startDateTime'] ?? '').toString(),
      endDateTime: (json['endDateTime'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      letterImageUrl: (json['letterImageUrl'] ?? '').toString(),
      status: (json['status'] ?? 'pending_faculty').toString(),
      currentStage: (json['currentStage'] ?? 'faculty').toString(),
      rejectedBy: (json['rejectedBy'] ?? '').toString(),
      facultyReview: parseReview(json['facultyReview']),
      hodReview: parseReview(json['hodReview']),
      principalReview: parseReview(json['principalReview']),
      createdAt: (json['createdAt'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }

  String get shortId => id.length >= 8 ? id.substring(0, 8).toUpperCase() : id;

  String get typeLabel => requestTypeLabel(requestType);

  String get statusLabel {
    switch (status) {
      case 'pending_faculty':
        return 'Pending Faculty';
      case 'pending_hod':
        return 'Pending HOD';
      case 'pending_principal':
        return 'Pending Principal';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return rejectedBy.isNotEmpty
            ? 'Rejected (${rejectedBy.toUpperCase()})'
            : 'Rejected';
      default:
        return status;
    }
  }

  String get formattedWindow {
    try {
      final start = DateTime.parse(startDateTime).toLocal();
      final end = DateTime.parse(endDateTime).toLocal();
      final df = DateFormat('MMM d, h:mm a');
      final sameDay = start.year == end.year &&
          start.month == end.month &&
          start.day == end.day;
      if (sameDay) {
        return '${DateFormat('MMM d, yyyy').format(start)} · ${DateFormat('h:mm a').format(start)} – ${DateFormat('h:mm a').format(end)}';
      }
      return '${df.format(start)} → ${df.format(end)}';
    } catch (_) {
      return '$startDateTime – $endDateTime';
    }
  }

  String get durationLabel {
    try {
      final start = DateTime.parse(startDateTime);
      final end = DateTime.parse(endDateTime);
      final diff = end.difference(start);
      if (diff.inDays >= 1) {
        final hours = diff.inHours % 24;
        return hours > 0 ? '${diff.inDays}d ${hours}h' : '${diff.inDays}d';
      }
      final mins = diff.inMinutes % 60;
      if (diff.inHours >= 1) {
        return mins > 0 ? '${diff.inHours}h ${mins}m' : '${diff.inHours}h';
      }
      return '${diff.inMinutes}m';
    } catch (_) {
      return '';
    }
  }
}

class RequestStats {
  final int total;
  final int pending;
  final int pendingAction;
  final int approved;
  final int rejected;
  final int internships;
  final Map<String, int> byDepartment;
  final Map<String, int> bySection;

  const RequestStats({
    this.total = 0,
    this.pending = 0,
    this.pendingAction = 0,
    this.approved = 0,
    this.rejected = 0,
    this.internships = 0,
    this.byDepartment = const {},
    this.bySection = const {},
  });

  factory RequestStats.fromJson(Map<String, dynamic> json) {
    Map<String, int> toIntMap(dynamic raw) {
      if (raw is Map) {
        return raw.map(
          (k, v) => MapEntry(k.toString(), (v is num) ? v.toInt() : 0),
        );
      }
      return {};
    }

    return RequestStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      pending: (json['pending'] as num?)?.toInt() ?? 0,
      pendingAction: (json['pendingAction'] as num?)?.toInt() ?? 0,
      approved: (json['approved'] as num?)?.toInt() ?? 0,
      rejected: (json['rejected'] as num?)?.toInt() ?? 0,
      internships: (json['internships'] as num?)?.toInt() ?? 0,
      byDepartment: toIntMap(json['byDepartment']),
      bySection: toIntMap(json['bySection']),
    );
  }
}

class StudentRecord {
  final String id;
  final String email;
  final String registrationNumber;
  final String name;
  final String department;
  final String section;
  final bool isCR;

  const StudentRecord({
    required this.id,
    required this.email,
    required this.registrationNumber,
    required this.name,
    required this.department,
    required this.section,
    this.isCR = false,
  });

  factory StudentRecord.fromJson(Map<String, dynamic> json) => StudentRecord(
        id: (json['id'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        registrationNumber: (json['registrationNumber'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        department: (json['department'] ?? '').toString(),
        section: (json['section'] ?? '').toString(),
        isCR: json['isCR'] == true,
      );
}

class CrApprovedEntry {
  final String id;
  final String studentName;
  final String studentRegistrationNumber;
  final String department;
  final String section;
  final String requestType;
  final String startDateTime;
  final String endDateTime;

  const CrApprovedEntry({
    required this.id,
    required this.studentName,
    required this.studentRegistrationNumber,
    required this.department,
    required this.section,
    required this.requestType,
    required this.startDateTime,
    required this.endDateTime,
  });

  factory CrApprovedEntry.fromJson(Map<String, dynamic> json) =>
      CrApprovedEntry(
        id: (json['id'] ?? '').toString(),
        studentName: (json['studentName'] ?? '').toString(),
        studentRegistrationNumber:
            (json['studentRegistrationNumber'] ?? '').toString(),
        department: (json['department'] ?? '').toString(),
        section: (json['section'] ?? '').toString(),
        requestType: (json['requestType'] ?? 'event').toString(),
        startDateTime: (json['startDateTime'] ?? '').toString(),
        endDateTime: (json['endDateTime'] ?? '').toString(),
      );

  String get formattedWindow {
    try {
      final start = DateTime.parse(startDateTime).toLocal();
      final end = DateTime.parse(endDateTime).toLocal();
      final sameDay = start.year == end.year &&
          start.month == end.month &&
          start.day == end.day;
      if (sameDay) {
        return '${DateFormat('MMM d').format(start)} · ${DateFormat('h:mm a').format(start)} – ${DateFormat('h:mm a').format(end)}';
      }
      final df = DateFormat('MMM d, h:mm a');
      return '${df.format(start)} → ${df.format(end)}';
    } catch (_) {
      return '$startDateTime – $endDateTime';
    }
  }
}

class CrApprovedSnapshot {
  final List<CrApprovedEntry> entries;
  final int upcomingCount;

  const CrApprovedSnapshot({
    this.entries = const [],
    this.upcomingCount = 0,
  });
}

class FacultyRecord {
  final String id;
  final String email;
  final String registrationNumber;
  final String name;
  final String department;
  final String assignedSection;

  const FacultyRecord({
    required this.id,
    required this.email,
    required this.registrationNumber,
    required this.name,
    required this.department,
    required this.assignedSection,
  });

  factory FacultyRecord.fromJson(Map<String, dynamic> json) => FacultyRecord(
        id: (json['id'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        registrationNumber: (json['registrationNumber'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        department: (json['department'] ?? '').toString(),
        assignedSection: (json['assignedSection'] ?? '').toString(),
      );
}

class HodRecord {
  final String id;
  final String email;
  final String registrationNumber;
  final String name;
  final String department;

  const HodRecord({
    required this.id,
    required this.email,
    required this.registrationNumber,
    required this.name,
    required this.department,
  });

  factory HodRecord.fromJson(Map<String, dynamic> json) => HodRecord(
        id: (json['id'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        registrationNumber: (json['registrationNumber'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        department: (json['department'] ?? '').toString(),
      );
}

class AccountRoleRecord {
  final String id;
  final String email;
  final String name;

  const AccountRoleRecord({
    required this.id,
    required this.email,
    required this.name,
  });

  factory AccountRoleRecord.fromJson(Map<String, dynamic> json) =>
      AccountRoleRecord(
        id: (json['id'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
      );
}

const List<String> kRequestTypes = [
  'cultural',
  'sports',
  'hackathon',
  'event',
  'internship',
  'other',
];

String requestTypeLabel(String type) {
  switch (type) {
    case 'cultural':
      return 'Cultural Event';
    case 'sports':
      return 'Sports / Games';
    case 'hackathon':
      return 'Hackathon';
    case 'event':
      return 'College Event';
    case 'internship':
      return 'Internship';
    default:
      return 'Other Leave';
  }
}

String formatIsoShort(String iso) {
  try {
    return DateFormat('MMM d, h:mm a').format(DateTime.parse(iso).toLocal());
  } catch (_) {
    return iso;
  }
}
