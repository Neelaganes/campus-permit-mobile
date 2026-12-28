import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiService {
  final String baseUrl;

  ApiService({String? baseUrl}) : baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalized$cleanPath').replace(
      queryParameters:
          (query != null && query.isNotEmpty) ? query : null,
    );
  }

  Future<Map<String, String>> _headers({bool requireAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (requireAuth) {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw const ApiException(401, 'Please sign in to continue.');
      }
      final token = await user.getIdToken();
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  dynamic _decodeResponse(http.Response res) {
    final body = res.body.isEmpty ? '{}' : res.body;
    dynamic decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      if (res.statusCode >= 200 && res.statusCode < 300) return body;
      throw ApiException(
        res.statusCode,
        'Unexpected server response (${res.statusCode}).',
      );
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }
    final detail =
        decoded is Map ? (decoded['detail'] ?? decoded['error']) : null;
    throw ApiException(
      res.statusCode,
      detail?.toString() ?? 'Request failed (${res.statusCode}).',
    );
  }

  Future<List<DepartmentConfig>> fetchDepartments() async {
    final res = await http
        .get(_uri('/api/departments'), headers: await _headers(requireAuth: false))
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    final list = data['departments'] as List? ?? [];
    return list
        .map((e) => DepartmentConfig.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> fetchMe() async {
    final res = await http
        .get(_uri('/api/me'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    return _decodeResponse(res) as Map<String, dynamic>;
  }

  Future<UserProfile> registerStudent({
    required String registrationNumber,
    required String name,
    required String department,
    required String section,
  }) async {
    final res = await http
        .post(
          _uri('/api/auth/register-student'),
          headers: await _headers(),
          body: jsonEncode({
            'registrationNumber': registrationNumber.trim(),
            'name': name.trim(),
            'department': department.trim(),
            'section': section.trim(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return UserProfile.fromJson(data['user'] as Map<String, dynamic>);
  }

  // ---- Requests & Letter Uploads ----

  Future<String> uploadLetterImage({
    required Uint8List bytes,
    required String contentType,
    required String filename,
  }) async {
    final res = await http
        .post(
          _uri('/api/letters/upload'),
          headers: await _headers(),
          body: jsonEncode({
            'contentType': contentType,
            'dataBase64': base64Encode(bytes),
            'filename': filename,
          }),
        )
        .timeout(const Duration(seconds: 30));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['url'] ?? '').toString();
  }

  Future<PermissionRequest> createRequest({
    required String requestType,
    required DateTime startDateTime,
    required DateTime endDateTime,
    required String reason,
    String letterImageUrl = '',
  }) async {
    final res = await http
        .post(
          _uri('/api/requests'),
          headers: await _headers(),
          body: jsonEncode({
            'requestType': requestType,
            'startDateTime': startDateTime.toUtc().toIso8601String(),
            'endDateTime': endDateTime.toUtc().toIso8601String(),
            'reason': reason.trim(),
            'letterImageUrl': letterImageUrl.trim(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return PermissionRequest.fromJson(data['request'] as Map<String, dynamic>);
  }

  Future<List<PermissionRequest>> listRequests({
    String? status,
    String? requestType,
    String? department,
    String? section,
    String scope = 'default',
    String? search,
  }) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty && status != 'all') {
      query['status'] = status;
    }
    if (requestType != null && requestType.isNotEmpty && requestType != 'all') {
      query['requestType'] = requestType;
    }
    if (department != null && department.isNotEmpty && department != 'all') {
      query['department'] = department;
    }
    if (section != null && section.isNotEmpty && section != 'all') {
      query['section'] = section;
    }
    if (scope != 'default') {
      query['scope'] = scope;
    }
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    final res = await http
        .get(_uri('/api/requests', query), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    final list = data['requests'] as List? ?? [];
    return list
        .map((e) => PermissionRequest.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RequestStats> fetchStats() async {
    final res = await http
        .get(_uri('/api/requests/stats'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return RequestStats.fromJson(data);
  }

  Future<PermissionRequest> reviewRequest({
    required String requestId,
    required String decision, // approved | rejected
    String remarks = '',
  }) async {
    final res = await http
        .post(
          _uri('/api/requests/$requestId/review'),
          headers: await _headers(),
          body: jsonEncode({
            'decision': decision,
            'remarks': remarks.trim(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return PermissionRequest.fromJson(data['request'] as Map<String, dynamic>);
  }

  Future<void> deleteRequest(String requestId) async {
    final res = await http
        .delete(_uri('/api/requests/$requestId'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  // ---- Scoped Faculty & HOD Directories ----

  Future<List<StudentRecord>> fetchFacultyStudents() async {
    final res = await http
        .get(_uri('/api/faculty/students'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['students'] as List? ?? [])
        .map((e) => StudentRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<StudentRecord> facultySetStudentCR({
    required String studentId,
    required bool isCR,
  }) async {
    final res = await http
        .post(
          _uri('/api/faculty/students/$studentId/cr'),
          headers: await _headers(),
          body: jsonEncode({'isCR': isCR}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return StudentRecord.fromJson(data['student'] as Map<String, dynamic>);
  }

  Future<CrApprovedSnapshot> fetchCrApprovedNow() async {
    final res = await http
        .get(_uri('/api/cr/approved-requests'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    final entries = (data['requests'] as List? ?? [])
        .map((e) => CrApprovedEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    final upcoming = (data['upcomingCount'] as num?)?.toInt() ?? 0;
    return CrApprovedSnapshot(entries: entries, upcomingCount: upcoming);
  }

  Future<List<StudentRecord>> fetchHodStudents() async {
    final res = await http
        .get(_uri('/api/hod/students'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['students'] as List? ?? [])
        .map((e) => StudentRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<FacultyRecord>> fetchHodFaculty() async {
    final res = await http
        .get(_uri('/api/hod/faculty'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['faculty'] as List? ?? [])
        .map((e) => FacultyRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---- Admin CRUD ----

  Future<void> adminSetPassword({
    required String role,
    required String recordId,
    required String newPassword,
  }) async {
    final res = await http
        .post(
          _uri('/api/admin/set-password'),
          headers: await _headers(),
          body: jsonEncode({
            'role': role.trim().toLowerCase(),
            'recordId': recordId.trim(),
            'newPassword': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<List<StudentRecord>> adminListStudents({String? department}) async {
    final q = (department != null && department != 'all')
        ? {'department': department}
        : null;
    final res = await http
        .get(_uri('/api/admin/students', q), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['students'] as List? ?? [])
        .map((e) => StudentRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> adminSaveStudent({
    String? id,
    required String registrationNumber,
    required String name,
    required String department,
    required String section,
    String email = '',
    String? password,
    String? loginId,
    String? username,
  }) async {
    final payload = <String, dynamic>{
      'registrationNumber': registrationNumber.trim(),
      'name': name.trim(),
      'department': department.trim(),
      'section': section.trim(),
      'email': email.trim(),
    };
    if (loginId != null && loginId.trim().isNotEmpty) {
      payload['loginId'] = loginId.trim();
    }
    if (username != null && username.trim().isNotEmpty) {
      payload['username'] = username.trim();
    }
    if (password != null && password.isNotEmpty) {
      payload['password'] = password;
    }
    final body = jsonEncode(payload);
    final res = id == null
        ? await http
            .post(_uri('/api/admin/students'),
                headers: await _headers(), body: body)
            .timeout(const Duration(seconds: 20))
        : await http
            .put(_uri('/api/admin/students/$id'),
                headers: await _headers(), body: body)
            .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<void> adminDeleteStudent(String id) async {
    final res = await http
        .delete(_uri('/api/admin/students/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<List<FacultyRecord>> adminListFaculty({String? department}) async {
    final q = (department != null && department != 'all')
        ? {'department': department}
        : null;
    final res = await http
        .get(_uri('/api/admin/faculty', q), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['faculty'] as List? ?? [])
        .map((e) => FacultyRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> adminSaveFaculty({
    String? id,
    required String registrationNumber,
    required String name,
    required String department,
    required String assignedSection,
    String email = '',
    String? password,
    String? loginId,
    String? username,
  }) async {
    final resolvedLoginId =
        (loginId != null && loginId.trim().isNotEmpty) ? loginId.trim() : '';
    final payload = <String, dynamic>{
      'registrationNumber': registrationNumber.trim().isNotEmpty
          ? registrationNumber.trim()
          : resolvedLoginId,
      'name': name.trim(),
      'department': department.trim(),
      'assignedSection': assignedSection.trim(),
      'email': email.trim(),
    };
    if (resolvedLoginId.isNotEmpty) {
      payload['loginId'] = resolvedLoginId;
    }
    if (username != null && username.trim().isNotEmpty) {
      payload['username'] = username.trim();
    }
    if (password != null && password.isNotEmpty) {
      payload['password'] = password;
    }
    final body = jsonEncode(payload);
    final res = id == null
        ? await http
            .post(_uri('/api/admin/faculty'),
                headers: await _headers(), body: body)
            .timeout(const Duration(seconds: 20))
        : await http
            .put(_uri('/api/admin/faculty/$id'),
                headers: await _headers(), body: body)
            .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<void> adminDeleteFaculty(String id) async {
    final res = await http
        .delete(_uri('/api/admin/faculty/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<List<HodRecord>> adminListHods() async {
    final res = await http
        .get(_uri('/api/admin/hods'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['hods'] as List? ?? [])
        .map((e) => HodRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> adminSaveHod({
    String? id,
    required String registrationNumber,
    required String name,
    required String department,
    String email = '',
    String? password,
    String? loginId,
    String? username,
  }) async {
    final resolvedLoginId =
        (loginId != null && loginId.trim().isNotEmpty) ? loginId.trim() : '';
    final payload = <String, dynamic>{
      'registrationNumber': registrationNumber.trim().isNotEmpty
          ? registrationNumber.trim()
          : resolvedLoginId,
      'name': name.trim(),
      'department': department.trim(),
      'email': email.trim(),
    };
    if (resolvedLoginId.isNotEmpty) {
      payload['loginId'] = resolvedLoginId;
    }
    if (username != null && username.trim().isNotEmpty) {
      payload['username'] = username.trim();
    }
    if (password != null && password.isNotEmpty) {
      payload['password'] = password;
    }
    final body = jsonEncode(payload);
    final res = id == null
        ? await http
            .post(_uri('/api/admin/hods'),
                headers: await _headers(), body: body)
            .timeout(const Duration(seconds: 20))
        : await http
            .put(_uri('/api/admin/hods/$id'),
                headers: await _headers(), body: body)
            .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<void> adminDeleteHod(String id) async {
    final res = await http
        .delete(_uri('/api/admin/hods/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<List<AccountRoleRecord>> adminListPrincipals() async {
    final res = await http
        .get(_uri('/api/admin/principals'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['principals'] as List? ?? [])
        .map((e) => AccountRoleRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> adminCreatePrincipal({
    required String name,
    String email = '',
    String? username,
    String? loginId,
    String? password,
  }) async {
    final payload = <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
    };
    if (username != null && username.trim().isNotEmpty) {
      payload['username'] = username.trim();
    }
    if (loginId != null && loginId.trim().isNotEmpty) {
      payload['loginId'] = loginId.trim();
    }
    if (password != null && password.isNotEmpty) {
      payload['password'] = password;
    }
    final res = await http
        .post(
          _uri('/api/admin/principals'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<void> adminDeletePrincipal(String id) async {
    final res = await http
        .delete(_uri('/api/admin/principals/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<List<AccountRoleRecord>> adminListAdmins() async {
    final res = await http
        .get(_uri('/api/admin/admins'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decodeResponse(res) as Map<String, dynamic>;
    return (data['admins'] as List? ?? [])
        .map((e) => AccountRoleRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> adminCreateAdmin({
    required String name,
    String email = '',
    String? username,
    String? loginId,
    String? password,
  }) async {
    final payload = <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
    };
    if (username != null && username.trim().isNotEmpty) {
      payload['username'] = username.trim();
    }
    if (loginId != null && loginId.trim().isNotEmpty) {
      payload['loginId'] = loginId.trim();
    }
    if (password != null && password.isNotEmpty) {
      payload['password'] = password;
    }
    final res = await http
        .post(
          _uri('/api/admin/admins'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<void> adminDeleteAdmin(String id) async {
    final res = await http
        .delete(_uri('/api/admin/admins/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<void> adminUpsertDepartment({
    required String id,
    required String name,
    required List<String> sections,
  }) async {
    final res = await http
        .post(
          _uri('/api/admin/departments'),
          headers: await _headers(),
          body: jsonEncode({
            'id': id.trim(),
            'name': name.trim(),
            'sections': sections,
          }),
        )
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }

  Future<void> adminDeleteDepartment(String id) async {
    final res = await http
        .delete(_uri('/api/admin/departments/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decodeResponse(res);
  }
}
