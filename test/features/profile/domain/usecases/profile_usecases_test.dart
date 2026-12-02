import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
import 'package:management_cabinet_medical_mobile/core/usecases/usecase.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/entities/user_profile.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/repositories/profile_repository.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/usecases/get_profile.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/usecases/get_specialization_options.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/usecases/update_profile.dart';

class _FakeProfileRepository implements ProfileRepository {
  @override
  Future<Either<Failure, UserProfile>> getProfile(String uid) async {
    return Right(UserProfile(
      uid: uid,
      fullName: 'Ada Lovelace',
      email: 'ada@example.com',
      phone: '5550101',
      specialization: 'Cardiology',
      bio: 'Consultant',
    ));
  }

  @override
  Future<Either<Failure, void>> updateProfile(
          UserProfile profile, File? image) async =>
      const Right(null);

  @override
  Future<Either<Failure, List<String>>> getSpecializationOptions() async =>
      const Right(['Cardiology', 'Pediatrics']);
}

void main() {
  test('gets a user profile by uid', () async {
    final result = await GetProfile(_FakeProfileRepository())('doctor-1');

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (profile) {
      expect(profile.uid, 'doctor-1');
      expect(profile.fullName, 'Ada Lovelace');
    });
  });

  test('updates a profile', () async {
    const profile = UserProfile(
      uid: 'doctor-1',
      fullName: 'Ada Byron',
      email: 'ada@example.com',
      phone: '5550101',
      specialization: 'Cardiology',
      bio: 'Consultant',
    );

    final result = await UpdateProfile(_FakeProfileRepository())(
      UpdateProfileParams(profile: profile),
    );

    expect(result.isRight(), isTrue);
  });

  test('gets specialization options', () async {
    final result = await GetSpecializationOptions(_FakeProfileRepository())(
      const NoParams(),
    );

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (options) {
      expect(options, ['Cardiology', 'Pediatrics']);
    });
  });
}
