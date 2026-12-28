import 'package:campus_permit_app/config/app_config.dart';
import 'package:campus_permit_app/main.dart';
import 'package:campus_permit_app/services/auth_controller.dart';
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

    // All 5 role options should be visible.
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Faculty'), findsOneWidget);
    expect(find.text('HOD'), findsOneWidget);
    expect(find.text('Principal'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);

    // Default role is Student -> Registration Number + Password + registration link.
    expect(find.text('Registration Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('New student? Register'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);

    // Switch to Faculty -> Login ID + Password.
    await tester.tap(find.text('Faculty'));
    await tester.pumpAndSettle();
    expect(find.text('Login ID'), findsOneWidget);
    expect(find.text('Registration Number'), findsNothing);
    expect(find.text('New student? Register'), findsNothing);

    // Switch to HOD -> Login ID + Password.
    await tester.tap(find.text('HOD'));
    await tester.pumpAndSettle();
    expect(find.text('Login ID'), findsOneWidget);
    expect(find.text('Username'), findsNothing);

    // Switch to Principal -> Username + Password.
    await tester.tap(find.text('Principal'));
    await tester.pumpAndSettle();
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Login ID'), findsNothing);

    // Switch to Admin -> Username + Password.
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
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
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.descendant(
        of: pwdField,
        matching: find.byType(TextField),
      )).obscureText,
      isFalse,
    );
  });
}
