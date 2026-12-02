import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
import 'package:management_cabinet_medical_mobile/core/usecases/usecase.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/entities/auth_user.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/delete_account.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/forgot_password.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_out.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/usecases/sign_up.dart';

class _FakeAuthRepository implements AuthRepository {
  final Future<Either<Failure, void>> Function()? googleHandler;
  final Future<Either<Failure, void>> Function()? signOutHandler;
  final Future<Either<Failure, void>> Function()? deleteHandler;
  final Future<Either<Failure, void>> Function(String)? forgotHandler;
  final Future<Either<Failure, void>> Function(Map<String, String>)? signUpHandler;

  _FakeAuthRepository({
    this.googleHandler,
    this.signOutHandler,
    this.deleteHandler,
    this.forgotHandler,
    this.signUpHandler,
  });

  @override
  AuthUser? get currentUser => null;

  @override
  Future<Either<Failure, void>> signInWithEmail(String email, String password) async =>
      const Right(null);

  @override
  Future<Either<Failure, void>> signInWithGoogle() async =>
      googleHandler?.call() ?? const Left(ServerFailure('google not implemented'));

  @override
  Future<Either<Failure, void>> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String specialization,
  }) async {
    if (signUpHandler == null) {
      return const Left(ServerFailure('sign up not implemented'));
    }
    return signUpHandler!({
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'password': password,
      'specialization': specialization,
    });
  }

  @override
  Future<Either<Failure, void>> forgotPassword(String email) async =>
      forgotHandler?.call(email) ??
      const Left(ServerFailure('forgot password not implemented'));

  @override
  Future<Either<Failure, void>> signOut() async =>
      signOutHandler?.call() ?? const Left(ServerFailure('sign out not implemented'));

  @override
  Future<Either<Failure, void>> deleteAccount() async =>
      deleteHandler?.call() ??
      const Left(ServerFailure('delete account not implemented'));
}

void main() {
  group('SignUp', () {
    test('forwards all registration fields', () async {
      Map<String, String>? captured;
      final repository = _FakeAuthRepository(
        signUpHandler: (fields) async {
          captured = fields;
          return const Right(null);
        },
      );

      final result = await SignUp(repository)(SignUpParams(
        fullName: 'Ada Lovelace',
        email: 'ada@example.com',
        phone: '5550101',
        password: 'secure123',
        specialization: 'Cardiology',
      ));

      expect(result.isRight(), isTrue);
      expect(captured, {
        'fullName': 'Ada Lovelace',
        'email': 'ada@example.com',
        'phone': '5550101',
        'password': 'secure123',
        'specialization': 'Cardiology',
      });
    });
  });

  group('ForgotPassword', () {
    test('returns success for a valid repository response', () async {
      final repository = _FakeAuthRepository(
        forgotHandler: (_) async => const Right(null),
      );

      final result = await ForgotPassword(repository)('ada@example.com');

      expect(result.isRight(), isTrue);
    });

    test('forwards repository failure', () async {
      final repository = _FakeAuthRepository(
        forgotHandler: (_) async => const Left(ServerFailure('email not found')),
      );

      final result = await ForgotPassword(repository)('missing@example.com');

      expect(result.isLeft(), isTrue);
    });
  });

  test('Google sign-in delegates to repository', () async {
    final repository = _FakeAuthRepository(
      googleHandler: () async => const Right(null),
    );

    final result = await SignInWithGoogle(repository)(const NoParams());

    expect(result.isRight(), isTrue);
  });

  test('sign-out delegates to repository', () async {
    final repository = _FakeAuthRepository(
      signOutHandler: () async => const Right(null),
    );

    final result = await SignOut(repository)(const NoParams());

    expect(result.isRight(), isTrue);
  });

  test('delete account delegates to repository', () async {
    final repository = _FakeAuthRepository(
      deleteHandler: () async => const Right(null),
    );

    final result = await DeleteAccount(repository)(const NoParams());

    expect(result.isRight(), isTrue);
  });
}
