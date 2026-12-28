class AppConfig {
  static const String appName = 'CampusPermit';

  /// Live API base URL.
  /// Can be overridden at build time with:
  ///   flutter build apk --dart-define=API_BASE_URL=https://your-api-url
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://campus-permit-api-543957535650.asia-southeast1.run.app',
  );

  /// OAuth 2.0 Web Client ID for Google Sign-In token verification.
  /// Pass at build time with:
  ///   flutter build apk --dart-define=GOOGLE_WEB_CLIENT_ID=your-web-client-id
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '',
  );

  /// Synthetic email domain used for role-based credential sign-in.
  static const String authEmailDomain = 'campuspermit.app';

  /// Builds the canonical authentication email for a role + identifier pair:
  /// `<role>.<sanitized_id>@campuspermit.app`
  /// Lowercases, strips whitespace, and keeps only `[a-z0-9._-]`.
  static String canonicalAuthEmail(String role, String identifier) {
    final cleanRole = _sanitizeSegment(role);
    final cleanId = _sanitizeSegment(identifier);
    return '$cleanRole.$cleanId@$authEmailDomain';
  }

  static String _sanitizeSegment(String raw) {
    final noSpaces = raw.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    return noSpaces.replaceAll(RegExp(r'[^a-z0-9._-]'), '');
  }
}

/// Top-level helper matching the backend canonical auth email rule.
String canonicalAuthEmail(String role, String identifier) =>
    AppConfig.canonicalAuthEmail(role, identifier);
