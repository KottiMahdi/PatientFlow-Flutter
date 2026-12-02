import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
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
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('doctor signs in and reaches the dashboard', (tester) async {
    final repository = _MockAuthRepository();
    when(() => repository.signInWithEmail(any(), any()))
        .thenAnswer((_) async => const Right(null));
    final authProvider = AuthProviderGlobal(
      signInWithEmail: SignInWithEmail(repository),
      signInWithGoogle: SignInWithGoogle(repository),
      signUp: SignUp(repository),
      forgotPassword: ForgotPassword(repository),
      signOut: SignOut(repository),
      deleteAccount: DeleteAccount(repository),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProviderGlobal>.value(
        value: authProvider,
        child: MaterialApp(
          home: const MedicalLoginPage(),
          routes: {
            'navigationBar': (_) => const Scaffold(body: Text('Dashboard')),
          },
        ),
      ),
    );
    await tester.enterText(
        find.byType(TextFormField).at(0), 'doctor@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'secure123');
    await tester.ensureVisible(find.text('Log In'));
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsOneWidget);
    verify(() => repository.signInWithEmail('doctor@example.com', 'secure123'))
        .called(1);
  });
}
