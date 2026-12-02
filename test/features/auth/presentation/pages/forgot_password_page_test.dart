import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/entities/auth_user.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/delete_account.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/forgot_password.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_in_with_email.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_out.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_up.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => null;

  @override
  Future<Either<Failure, void>> signInWithEmail(String email, String password) async =>
      const Right(null);

  @override
  Future<Either<Failure, void>> signInWithGoogle() async => const Right(null);

  @override
  Future<Either<Failure, void>> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String specialization,
  }) async =>
      const Right(null);

  @override
  Future<Either<Failure, void>> forgotPassword(String email) async =>
      const Right(null);

  @override
  Future<Either<Failure, void>> signOut() async => const Right(null);

  @override
  Future<Either<Failure, void>> deleteAccount() async => const Right(null);
}

void main() {
  testWidgets('forgot-password form validates email', (tester) async {
    final repository = _FakeAuthRepository();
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
        child: const MaterialApp(home: ForgotPasswordPage()),
      ),
    );

    await tester.ensureVisible(find.text('Reset Password'));
    await tester.tap(find.text('Reset Password'));
    await tester.pump();

    expect(find.text('Please enter your email address'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'not-an-email');
    await tester.tap(find.text('Reset Password'));
    await tester.pump();

    expect(find.text('Please enter a valid email address'), findsOneWidget);
  });

  testWidgets('forgot-password accepts a valid email', (tester) async {
    final repository = _FakeAuthRepository();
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
        child: MaterialApp(
          home: const ForgotPasswordPage(),
          routes: {
            'login': (_) => const Scaffold(body: Text('Login')),
          },
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'ada@example.com');
    await tester.ensureVisible(find.text('Reset Password'));
    await tester.tap(find.text('Reset Password'));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);
  });
}
