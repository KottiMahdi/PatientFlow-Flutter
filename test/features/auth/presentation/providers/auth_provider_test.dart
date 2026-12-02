import 'dart:async';

import 'package:dartz/dartz.dart';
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
import 'package:management_cabinet_medical_mobile/features/auth/presentation/providers/auth_provider.dart';

class _FakeAuthRepository implements AuthRepository {
  Future<Either<Failure, void>> googleResult =
      Future.value(const Right(null));
  Future<Either<Failure, void>> signUpResult =
      Future.value(const Right(null));
  Future<Either<Failure, void>> forgotResult =
      Future.value(const Right(null));
  Future<Either<Failure, void>> signOutResult =
      Future.value(const Right(null));
  Future<Either<Failure, void>> deleteResult =
      Future.value(const Right(null));

  @override
  AuthUser? get currentUser => null;

  @override
  Future<Either<Failure, void>> signInWithEmail(String email, String password) async =>
      const Right(null);

  @override
  Future<Either<Failure, void>> signInWithGoogle() => googleResult;

  @override
  Future<Either<Failure, void>> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String specialization,
  }) => signUpResult;

  @override
  Future<Either<Failure, void>> forgotPassword(String email) => forgotResult;

  @override
  Future<Either<Failure, void>> signOut() => signOutResult;

  @override
  Future<Either<Failure, void>> deleteAccount() => deleteResult;
}

AuthProviderGlobal _provider(_FakeAuthRepository repository) {
  return AuthProviderGlobal(
    signInWithEmail: SignInWithEmail(repository),
    signInWithGoogle: SignInWithGoogle(repository),
    signUp: SignUp(repository),
    forgotPassword: ForgotPassword(repository),
    signOut: SignOut(repository),
    deleteAccount: DeleteAccount(repository),
  );
}

void main() {
  test('loading is set until registration completes', () async {
    final completer = Completer<Either<Failure, void>>();
    final repository = _FakeAuthRepository()..signUpResult = completer.future;
    final provider = _provider(repository);

    final future = provider.register(
      fullName: 'Ada Lovelace',
      email: 'ada@example.com',
      phone: '5550101',
      password: 'secure123',
      specialization: 'Cardiology',
    );

    expect(provider.isLoading, isTrue);
    completer.complete(const Right(null));

    expect(await future, isTrue);
    expect(provider.isLoading, isFalse);
  });

  test('failed registration exposes the repository error', () async {
    final repository = _FakeAuthRepository()
      ..signUpResult = Future.value(const Left(ServerFailure('email exists')));
    final provider = _provider(repository);

    expect(await provider.register(
      fullName: 'Ada Lovelace',
      email: 'ada@example.com',
      phone: '5550101',
      password: 'secure123',
      specialization: 'Cardiology',
    ), isFalse);
    expect(provider.error, 'email exists');
  });

  test('password reset success and failure update provider state', () async {
    final successRepository = _FakeAuthRepository();
    final successProvider = _provider(successRepository);
    expect(await successProvider.resetPassword('ada@example.com'), isTrue);

    final failureRepository = _FakeAuthRepository()
      ..forgotResult =
          Future.value(const Left(ServerFailure('email not found')));
    final failureProvider = _provider(failureRepository);
    expect(await failureProvider.resetPassword('missing@example.com'), isFalse);
    expect(failureProvider.error, 'email not found');
  });

  test('Google login and account deletion return repository results', () async {
    final successRepository = _FakeAuthRepository();
    final successProvider = _provider(successRepository);

    expect(await successProvider.loginWithGoogle(), isTrue);
    expect(await successProvider.deleteUserAccount(), isTrue);

    final failureRepository = _FakeAuthRepository()
      ..googleResult =
          Future.value(const Left(ServerFailure('Google cancelled')))
      ..deleteResult =
          Future.value(const Left(ServerFailure('delete denied')));
    final failureProvider = _provider(failureRepository);

    expect(await failureProvider.loginWithGoogle(), isFalse);
    expect(failureProvider.error, 'Google cancelled');
    expect(await failureProvider.deleteUserAccount(), isFalse);
    expect(failureProvider.error, 'delete denied');
  });

  test('logout clears state and can clear errors', () async {
    final repository = _FakeAuthRepository()
      ..signOutResult = Future.value(const Right(null));
    final provider = _provider(repository);

    await provider.logout();
    provider.clearError();

    expect(provider.error, isEmpty);
  });
}
