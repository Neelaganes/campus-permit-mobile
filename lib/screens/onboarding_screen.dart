import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Account Access'),
        actions: [
          TextButton.icon(
            onPressed: auth.busy ? null : () => auth.signOut(),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppTheme.pendingBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppTheme.pending.withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 32,
                            color: AppTheme.pending,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Account Not Registered Yet',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        auth.pendingEmail.isNotEmpty
                            ? 'You signed in as ${auth.pendingEmail}, but this account has not been added to CampusPermit yet.'
                            : 'This account has not been added to CampusPermit yet.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.cardBorderBlue.withValues(alpha: 0.6),
                          ),
                        ),
                        child: const Text(
                          'Self-registration is disabled. All Student, Faculty, HOD, and Principal accounts are created and managed only by your College Admin.\n\nPlease contact your Admin to create your account and share your login details (or link this email for Google Sign-In).',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textPrimary,
                            height: 1.45,
                          ),
                        ),
                      ),
                      if (auth.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        ErrorBanner(
                          message: auth.errorMessage!,
                          onDismiss: auth.clearError,
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: auth.busy ? null : () => auth.refreshProfile(),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Check Again'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: auth.busy ? null : () => auth.signOut(),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Back to Sign In'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
