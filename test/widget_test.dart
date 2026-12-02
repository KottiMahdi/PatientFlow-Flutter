// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/delete_account.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/forgot_password.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_out.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_up.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/providers/auth_provider.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  testWidgets('login form validates required fields', (tester) async {
    final repository = _MockAuthRepository();
    final provider = AuthProviderGlobal(
      signInWithEmail: SignInWithEmail(repository),
      signInWithGoogle: SignInWithGoogle(repository),
      signUp: SignUp(repository),
      forgotPassword: ForgotPassword(repository),
      signOut: SignOut(repository),
      deleteAccount: DeleteAccount(repository),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProviderGlobal>.value(
        value: provider,
        child: const MaterialApp(home: MedicalLoginPage()),
      ),
    );
    await tester.ensureVisible(find.text('Log In'));
    await tester.tap(find.text('Log In'));
    await tester.pump();

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });
}
