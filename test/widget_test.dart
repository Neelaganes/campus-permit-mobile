import 'package:campus_permit_app/config/app_config.dart';
import 'package:campus_permit_app/main.dart';
import 'package:campus_permit_app/services/auth_controller.dart';
import 'package:campus_permit_app/utils/validators.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('canonicalAuthEmail sanitizes role and identifier', () {
    expect(
      canonicalAuthEmail('Student', ' 22CSE 001! '),
      'student.22cse001@campuspermit.app',
    );
    expect(
      canonicalAuthEmail('HOD', 'hod_cse.1@college'),
      'hod.hod_cse.1college@campuspermit.app',
    );
    expect(
      canonicalAuthEmail('Principal', 'Dr. Rao-01'),
      'principal.dr.rao-01@campuspermit.app',
    );
  });

  testWidgets('SignInScreen updates dynamic input labels per role', (
    WidgetTester tester,
  ) async {
    final auth = AuthController(
      initializeFirebase: false,
      initialStatus: AuthStatus.unauthenticated,
    );

    await tester.pumpWidget(CampusPermitApp(authController: auth));
    await tester.pumpAndSettle();

    // Role dropdown starts on Student -> Registration Number + Password + registration link.
    final roleDropdown = find.byKey(const ValueKey('role_dropdown'));
    expect(roleDropdown, findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Registration Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('New student? Register'), findsNothing);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);

    Future<void> chooseRole(String label) async {
      await tester.ensureVisible(roleDropdown);
      await tester.pumpAndSettle();
      await tester.tap(roleDropdown);
      await tester.pumpAndSettle();
      // Dropdown menu overlay renders the selected option last.
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    // Open dropdown to verify all 5 roles exist in the menu list.
    await tester.tap(roleDropdown);
    await tester.pumpAndSettle();
    expect(find.text('Student'), findsWidgets);
    expect(find.text('Faculty'), findsWidgets);
    expect(find.text('HOD'), findsWidgets);
    expect(find.text('Principal'), findsWidgets);
    expect(find.text('Admin'), findsWidgets);

    // Switch to Faculty -> Login ID + Password.
    await tester.tap(find.text('Faculty').last);
    await tester.pumpAndSettle();
    expect(find.text('Login ID'), findsOneWidget);
    expect(find.text('Registration Number'), findsNothing);
    expect(find.text('New student? Register'), findsNothing);

    // Switch to HOD -> Login ID + Password.
    await chooseRole('HOD');
    expect(find.text('Login ID'), findsOneWidget);
    expect(find.text('Username'), findsNothing);

    // Switch to Principal -> Username + Password.
    await chooseRole('Principal');
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Login ID'), findsNothing);

    // Switch to Admin -> Username + Password.
    await chooseRole('Admin');
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Login ID'), findsNothing);

    // Password visibility toggle works.
    final pwdField = find.byKey(const ValueKey('login_password_field'));
    expect(
      tester.widget<TextField>(find.descendant(
        of: pwdField,
        matching: find.byType(TextField),
      )).obscureText,
      isTrue,
    );
    final toggleIcon = find.byIcon(Icons.visibility_outlined);
    await tester.ensureVisible(toggleIcon);
    await tester.pumpAndSettle();
    await tester.tap(toggleIcon);
    await tester.pump();
    expect(
      tester.widget<TextField>(find.descendant(
        of: pwdField,
        matching: find.byType(TextField),
      )).obscureText,
      isFalse,
    );

    // Tapping Sign In with empty fields opens the validation popup dialog.
    final signInBtn = find.widgetWithText(FilledButton, 'Sign In');
    await tester.ensureVisible(signInBtn);
    await tester.pumpAndSettle();
    await tester.tap(signInBtn);
    await tester.pumpAndSettle();
    expect(find.text('Sign-in Validation'), findsOneWidget);
    expect(find.text('Enter your username.'), findsAtLeastNWidgets(1));
    expect(find.text('Enter your password.'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Sign-in Validation'), findsNothing);
  });

  test('Validators catch invalid IDs, names, emails, URLs, dates, and reasons',
      () {
    expect(Validators.validateIdentifier('22L31A0501'), isNull);
    expect(Validators.validateIdentifier('bad id!'), isNotNull);
    expect(Validators.validateIdentifier('a'), isNotNull);

    expect(Validators.validatePersonName('G. Preetham'), isNull);
    expect(Validators.validatePersonName('12345'), isNotNull);

    expect(Validators.validateOptionalEmail(''), isNull);
    expect(Validators.validateOptionalEmail('student@vignaniit.edu.in'), isNull);
    expect(Validators.validateOptionalEmail('not-an-email'), isNotNull);

    expect(Validators.validatePassword('      '), isNotNull);
    expect(Validators.validatePassword('12345'), isNotNull);
    expect(Validators.validatePassword('Strong#123'), isNull);

    expect(Validators.validateReason('short'), isNotNull);
    expect(
      Validators.validateReason('Attending Smart India Hackathon finals.'),
      isNull,
    );

    expect(Validators.validateOptionalUrl(''), isNull);
    expect(Validators.validateOptionalUrl('https://'), isNotNull);
    expect(
      Validators.validateOptionalUrl('https://example.com/letter.jpg'),
      isNull,
    );

    expect(Validators.validateDeptCode('CSE-AI'), isNull);
    expect(Validators.validateDeptCode('CSE AI!'), isNotNull);

    expect(Validators.validateSectionsCsv('A, B, C'), isNull);
    expect(Validators.validateSectionsCsv('  ,  '), isNotNull);

    final now = DateTime(2026, 12, 28, 9, 0);
    expect(
      Validators.validateDateRange(now, now.add(const Duration(minutes: 5))),
      isNotNull,
    );
    expect(
      Validators.validateDateRange(now, now.add(const Duration(hours: 2))),
      isNull,
    );

    expect(Validators.checkPasswordStrength('abcdef').score, 1);
    expect(Validators.checkPasswordStrength('Campus@2026').score, 4);
  });
}
