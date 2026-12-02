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
import 'package:management_cabinet_medical_mobile/features/auth/presentation/pages/inscription_page.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/entities/patient.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/repositories/patient_repository.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/usecases/add_patient.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/usecases/delete_patient.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/usecases/fetch_patient_antecedents.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/usecases/get_antecedents_options.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/usecases/get_dropdown_options.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/usecases/get_patients.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/usecases/save_patient_antecedents.dart';
import 'package:management_cabinet_medical_mobile/features/patient/domain/usecases/update_patient.dart';
import 'package:management_cabinet_medical_mobile/features/patient/presentation/providers/patient_provider.dart';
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

class _FakePatientRepository implements PatientRepository {
  @override
  Future<Either<Failure, List<PatientEntity>>> getPatients() async =>
      const Right([]);

  @override
  Future<Either<Failure, bool>> addPatient(PatientEntity patient) async =>
      const Right(true);

  @override
  Future<Either<Failure, bool>> updatePatient(PatientEntity patient) async =>
      const Right(true);

  @override
  Future<Either<Failure, bool>> deletePatient(String patientId) async =>
      const Right(true);

  @override
  Future<Either<Failure, List<String>>> getDropdownOptions(String document) async =>
      const Right(['Cardiology', 'Pediatrics']);

  @override
  Future<Either<Failure, Map<String, List<String>>>> fetchPatientAntecedents(
          String patientId) async =>
      const Right({});

  @override
  Future<Either<Failure, bool>> savePatientAntecedents(
          String patientId, Map<String, List<String>> categoryItems) async =>
      const Right(true);

  @override
  Future<Either<Failure, List<String>>> getAntecedentsOptions(
          String document) async =>
      const Right([]);
}

void main() {
  testWidgets('signup form validates required fields after terms acceptance',
      (tester) async {
    final authRepository = _FakeAuthRepository();
    final authProvider = AuthProviderGlobal(
      signInWithEmail: SignInWithEmail(authRepository),
      signInWithGoogle: SignInWithGoogle(authRepository),
      signUp: SignUp(authRepository),
      forgotPassword: ForgotPassword(authRepository),
      signOut: SignOut(authRepository),
      deleteAccount: DeleteAccount(authRepository),
    );

    final patientRepository = _FakePatientRepository();
    final patientProvider = PatientProviderGlobal(
      getPatientsUseCase: GetPatients(patientRepository),
      addPatientUseCase: AddPatient(patientRepository),
      updatePatientUseCase: UpdatePatient(patientRepository),
      deletePatientUseCase: DeletePatient(patientRepository),
      getDropdownOptionsUseCase: GetDropdownOptions(patientRepository),
      fetchPatientAntecedentsUseCase:
          FetchPatientAntecedents(patientRepository),
      savePatientAntecedentsUseCase:
          SavePatientAntecedents(patientRepository),
      getAntecedentsOptionsUseCase:
          GetAntecedentsOptions(patientRepository),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProviderGlobal>.value(value: authProvider),
          ChangeNotifierProvider<PatientProviderGlobal>.value(
              value: patientProvider),
        ],
        child: const MaterialApp(home: MedicalSignUpPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sign Up'));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Sign Up'));
    await tester.pump();

    expect(find.text('Please enter your full name'), findsOneWidget);
    expect(find.text('Please enter your email address'), findsOneWidget);
    expect(find.text('Please enter your phone number'), findsOneWidget);
    expect(find.text('Please enter a password'), findsOneWidget);
    expect(find.text('Please confirm your password'), findsOneWidget);
  });
}
