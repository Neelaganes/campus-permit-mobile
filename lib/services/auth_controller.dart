import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/app_config.dart';
import '../models/models.dart';
import 'api_service.dart';

enum AuthStatus { loading, unauthenticated, unregistered, authenticated }

const List<DepartmentConfig> _fallbackDepartments = [
  DepartmentConfig(
    id: 'CSE',
    name: 'Computer Science & Engineering',
    sections: ['A', 'B', 'C', 'D'],
  ),
  DepartmentConfig(
    id: 'CSE-AI',
    name: 'CSE (Artificial Intelligence)',
    sections: ['A', 'B'],
  ),
  DepartmentConfig(
    id: 'CSE-DS',
    name: 'CSE (Data Science)',
    sections: ['A', 'B'],
  ),
  DepartmentConfig(
    id: 'CSE-CS',
    name: 'CSE (Cyber Security)',
    sections: ['A', 'B'],
  ),
  DepartmentConfig(
    id: 'AIDS',
    name: 'Artificial Intelligence & Data Science',
    sections: ['A', 'B'],
  ),
  DepartmentConfig(
    id: 'IT',
    name: 'Information Technology',
    sections: ['A', 'B'],
  ),
  DepartmentConfig(
    id: 'ECE',
    name: 'Electronics & Communication Engineering',
    sections: ['A', 'B', 'C'],
  ),
  DepartmentConfig(
    id: 'ECM',
    name: 'Electronics & Computer Engineering',
    sections: ['A', 'B'],
  ),
  DepartmentConfig(
    id: 'EEE',
    name: 'Electrical & Electronics Engineering',
    sections: ['A', 'B'],
  ),
  DepartmentConfig(
    id: 'MECH',
    name: 'Mechanical Engineering',
    sections: ['A', 'B'],
  ),
  DepartmentConfig(
    id: 'CIVIL',
    name: 'Civil Engineering',
    sections: ['A', 'B'],
  ),
];

class AuthController extends ChangeNotifier {
  final ApiService api;
  final bool _initializeFirebase;
  FirebaseAuth? _authRef;
  StreamSubscription<User?>? _authSub;

  AuthStatus status = AuthStatus.loading;
  UserProfile? profile;
  String pendingEmail = '';
  String pendingName = '';
  List<DepartmentConfig> departments = const [];
  String? errorMessage;
  bool busy = false;
  bool _googleInitialized = false;
  bool _suppressAutoAuthCheck = false;

  FirebaseAuth get _auth => _authRef ??= FirebaseAuth.instance;

  AuthController({
    ApiService? api,
    bool initializeFirebase = true,
    List<DepartmentConfig>? initialDepartments,
    AuthStatus? initialStatus,
  })  : api = api ?? ApiService(),
        _initializeFirebase = initializeFirebase {
    if (initialDepartments != null) {
      departments = initialDepartments;
    } else if (!initializeFirebase) {
      departments = _fallbackDepartments;
    }
    if (initialStatus != null) {
      status = initialStatus;
    } else if (!initializeFirebase) {
      status = AuthStatus.unauthenticated;
    }
    if (_initializeFirebase) {
      _init();
    }
  }

  Future<void> _init() async {
    _authSub = _auth.authStateChanges().listen(_onAuthChanged);
    await _loadDepartments();
  }

  void clearError() {
    if (errorMessage != null) {
      errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: AppConfig.googleWebClientId,
    );
    _googleInitialized = true;
  }

  Future<void> _loadDepartments() async {
    try {
      departments = await api.fetchDepartments();
      notifyListeners();
    } catch (_) {
      // Fallback defaults only if device is temporarily offline during boot.
      if (departments.isEmpty) {
        departments = _fallbackDepartments;
        notifyListeners();
      }
    }
  }

  Future<void> refreshDepartments() => _loadDepartments();

  Future<void> _onAuthChanged(User? firebaseUser) async {
    if (_suppressAutoAuthCheck) return;
    errorMessage = null;
    if (firebaseUser == null) {
      profile = null;
      pendingEmail = '';
      pendingName = '';
      status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    status = AuthStatus.loading;
    notifyListeners();

    try {
      final me = await api.fetchMe();
      await _loadDepartments();
      if (me['registered'] == true && me['user'] is Map<String, dynamic>) {
        profile = UserProfile.fromJson(me['user'] as Map<String, dynamic>);
        status = AuthStatus.authenticated;
      } else {
        pendingEmail = (me['email'] ?? firebaseUser.email ?? '').toString();
        pendingName =
            (me['displayName'] ?? firebaseUser.displayName ?? '').toString();
        profile = null;
        status = AuthStatus.unregistered;
      }
    } catch (e) {
      errorMessage = e.toString();
      status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (!_initializeFirebase) return;
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return;
    await _onAuthChanged(firebaseUser);
  }

  String _friendlyAuthError(FirebaseAuthException e, {String? roleLabel}) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return roleLabel != null
            ? 'Invalid $roleLabel credentials. Please check your ID and password.'
            : 'Invalid credentials. Please check and try again.';
      case 'email-already-in-use':
        return 'An account with this registration number already exists. Try signing in instead.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'invalid-email':
        return 'Please enter a valid identifier (letters, numbers, dots, underscores, or hyphens).';
      case 'user-disabled':
        return 'This account has been disabled. Contact your college administrator.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please wait a moment and try again.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is not enabled yet. Please ask your Admin to enable it in Authentication settings.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }

  String _roleDisplay(String role) {
    switch (role.toLowerCase()) {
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

  Future<bool> signInWithRoleCredentials(
    String role,
    String identifier,
    String password,
  ) async {
    final trimmedId = identifier.trim();
    if (trimmedId.isEmpty) {
      errorMessage = 'Please enter your identifier.';
      notifyListeners();
      return false;
    }
    if (password.isEmpty) {
      errorMessage = 'Please enter your password.';
      notifyListeners();
      return false;
    }

    final email = canonicalAuthEmail(role, trimmedId);
    if (email.startsWith('${role.toLowerCase()}.@')) {
      errorMessage = 'Enter a valid identifier using letters or numbers.';
      notifyListeners();
      return false;
    }

    busy = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return true;
    } on FirebaseAuthException catch (e) {
      errorMessage = _friendlyAuthError(e, roleLabel: _roleDisplay(role));
      return false;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> registerStudentWithCredentials({
    required String registrationNumber,
    required String name,
    required String department,
    required String section,
    required String password,
  }) async {
    final regNo = registrationNumber.trim();
    final email = canonicalAuthEmail('student', regNo);
    if (email.startsWith('student.@')) {
      return 'Enter a valid registration number using letters or numbers.';
    }

    busy = true;
    errorMessage = null;
    _suppressAutoAuthCheck = true;
    notifyListeners();

    User? createdAuthUser;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      createdAuthUser = cred.user;
      if (createdAuthUser != null && name.trim().isNotEmpty) {
        await createdAuthUser.updateDisplayName(name.trim());
      }
      final createdProfile = await api.registerStudent(
        registrationNumber: regNo,
        name: name.trim(),
        department: department.trim(),
        section: section.trim(),
      );
      profile = createdProfile;
      status = AuthStatus.authenticated;
      await _loadDepartments();
      return null;
    } on FirebaseAuthException catch (e) {
      final msg = _friendlyAuthError(e, roleLabel: 'Student');
      errorMessage = msg;
      return msg;
    } catch (e) {
      // Avoid leaving an unregistered auth account behind so the student can retry.
      if (createdAuthUser != null) {
        try {
          await createdAuthUser.delete();
        } catch (_) {
          try {
            await _auth.signOut();
          } catch (_) {}
        }
      }
      final msg = e.toString();
      errorMessage = msg;
      return msg;
    } finally {
      _suppressAutoAuthCheck = false;
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signInWithGoogle() async {
    busy = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final googleAuth = account.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          401,
          'Could not obtain Google sign-in token. Please try again.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await _auth.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      final desc = (e.description ?? '').trim();
      final looksLikeConfigError = desc.isNotEmpty &&
          (desc.toLowerCase().contains('developer') ||
              desc.toLowerCase().contains('config') ||
              desc.toLowerCase().contains('sha') ||
              desc.toLowerCase().contains('credential') ||
              desc.toLowerCase().contains('10'));
      if (e.code != GoogleSignInExceptionCode.canceled || looksLikeConfigError) {
        errorMessage = desc.isNotEmpty
            ? 'Google sign-in failed: $desc'
            : 'Google sign-in failed (${e.code.name}). Please check your internet or SHA-1 configuration.';
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> registerStudent({
    required String registrationNumber,
    required String name,
    required String department,
    required String section,
  }) async {
    busy = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await api.registerStudent(
        registrationNumber: registrationNumber,
        name: name,
        department: department,
        section: section,
      );
      profile = created;
      status = AuthStatus.authenticated;
      return true;
    } catch (e) {
      errorMessage = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    busy = true;
    notifyListeners();
    try {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
    if (_initializeFirebase) {
      await _auth.signOut();
    } else {
      profile = null;
      status = AuthStatus.unauthenticated;
    }
    busy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
