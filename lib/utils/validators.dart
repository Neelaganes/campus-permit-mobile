import 'package:flutter/material.dart';

class PasswordStrength {
  final int score; // 0..4
  final String label;
  final Color color;

  const PasswordStrength({
    required this.score,
    required this.label,
    required this.color,
  });
}

class Validators {
  static final RegExp _idPattern = RegExp(r'^[A-Za-z0-9._-]+$');
  static final RegExp _deptCodePattern = RegExp(r'^[A-Za-z0-9_-]+$');
  static final RegExp _hasLetterPattern = RegExp(r'[A-Za-z]');
  static final RegExp _emailPattern =
      RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

  static String? validateIdentifier(
    String? value, {
    String label = 'identifier',
    int minLen = 2,
    int maxLen = 64,
  }) {
    final v = (value ?? '').trim();
    if (v.isEmpty) {
      return 'Enter your ${label.toLowerCase()}.';
    }
    if (v.length < minLen) {
      return '$label must be at least $minLen characters.';
    }
    if (v.length > maxLen) {
      return '$label cannot exceed $maxLen characters.';
    }
    if (!_idPattern.hasMatch(v)) {
      return 'Use only letters, numbers, dots, underscores, or hyphens.';
    }
    return null;
  }

  static String? validatePersonName(String? value, {String label = 'Full name'}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) {
      return 'Enter $label.';
    }
    if (v.length < 2) {
      return '$label must be at least 2 characters.';
    }
    if (v.length > 120) {
      return '$label cannot exceed 120 characters.';
    }
    if (!_hasLetterPattern.hasMatch(v)) {
      return '$label must include letters.';
    }
    return null;
  }

  static String? validateOptionalEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    if (v.length > 254 || !_emailPattern.hasMatch(v)) {
      return 'Enter a valid email address (e.g. name@college.edu).';
    }
    return null;
  }

  static String? validatePassword(
    String? value, {
    bool required = true,
    int minLen = 6,
  }) {
    final v = value ?? '';
    if (v.isEmpty) {
      return required ? 'Enter your password.' : null;
    }
    if (v.trim().isEmpty) {
      return 'Password cannot be only spaces.';
    }
    if (v.length < minLen) {
      return 'Password must be at least $minLen characters.';
    }
    if (v.length > 128) {
      return 'Password cannot exceed 128 characters.';
    }
    return null;
  }

  static String? validateReason(String? value, {int minLen = 10, int maxLen = 1500}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) {
      return 'Describe the reason for your permission request.';
    }
    if (v.length < minLen) {
      return 'Enter at least $minLen characters with clear event/leave details.';
    }
    if (v.length > maxLen) {
      return 'Reason cannot exceed $maxLen characters.';
    }
    return null;
  }

  static String? validateOptionalUrl(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    final uri = Uri.tryParse(v);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty ||
        !uri.host.contains('.')) {
      return 'Enter a valid http:// or https:// image URL.';
    }
    if (v.length > 2048) {
      return 'URL is too long (max 2048 characters).';
    }
    return null;
  }

  static String? validateDeptCode(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter a department code (e.g. CSE).';
    if (v.length < 2 || v.length > 32) {
      return 'Department code must be 2–32 characters.';
    }
    if (!_deptCodePattern.hasMatch(v)) {
      return 'Use only letters, numbers, hyphens, or underscores.';
    }
    return null;
  }

  static String? validateSectionsCsv(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return 'Enter at least one section (e.g. A, B, C).';
    final parts = raw
        .split(',')
        .map((e) => e.trim().toUpperCase())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'Enter at least one valid section.';
    if (parts.length > 25) return 'Maximum 25 sections per department.';
    for (final s in parts) {
      if (s.length > 16 || !_deptCodePattern.hasMatch(s)) {
        return 'Invalid section "$s". Use letters or numbers separated by commas.';
      }
    }
    return null;
  }

  static String? validateDateRange(DateTime start, DateTime end) {
    if (!end.isAfter(start)) {
      return 'End date & time must be after start date & time.';
    }
    if (end.difference(start).inMinutes < 15) {
      return 'Permission duration must be at least 15 minutes.';
    }
    return null;
  }

  static PasswordStrength checkPasswordStrength(String value) {
    if (value.isEmpty) {
      return const PasswordStrength(
        score: 0,
        label: '',
        color: Color(0xFF94A3B8),
      );
    }
    var points = 0;
    if (value.length >= 6) points++;
    if (value.length >= 10) points++;
    if (RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value)) {
      points++;
    }
    if (RegExp(r'[0-9]').hasMatch(value) ||
        RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
      points++;
    }
    if (points <= 1) {
      return const PasswordStrength(
        score: 1,
        label: 'Weak',
        color: Color(0xFFDC2626),
      );
    }
    if (points == 2) {
      return const PasswordStrength(
        score: 2,
        label: 'Fair',
        color: Color(0xFFD97706),
      );
    }
    if (points == 3) {
      return const PasswordStrength(
        score: 3,
        label: 'Good',
        color: Color(0xFF0284C7),
      );
    }
    return const PasswordStrength(
      score: 4,
      label: 'Strong',
      color: Color(0xFF059669),
    );
  }
}
