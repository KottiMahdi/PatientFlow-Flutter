import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:management_cabinet_medical_mobile/features/auth/domain/entities/auth_user.dart';
import 'package:management_cabinet_medical_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/entities/user_profile.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/usecases/get_profile.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/usecases/get_specialization_options.dart';
import 'package:management_cabinet_medical_mobile/features/profile/domain/usecases/update_profile.dart';
import 'package:management_cabinet_medical_mobile/features/profile/presentation/providers/profile_provider.dart';

class _MockAuthProvider extends Mock implements AuthProviderGlobal {}

class _MockGetProfile extends Mock implements GetProfile {}

class _MockUpdateProfile extends Mock implements UpdateProfile {}

class _MockGetSpecializationOptions extends Mock
    implements GetSpecializationOptions {}

void main() {
  testWidgets('loads profile values and tracks edits', (tester) async {
    final authProvider = _MockAuthProvider();
    final getProfile = _MockGetProfile();
    const profile = UserProfile(
      uid: 'doctor-1',
      fullName: 'Dr Ada Lovelace',
      email: 'ada@example.com',
      phone: '5550101',
      specialization: 'Cardiology',
      bio: 'Consultant',
    );
    when(() => authProvider.user).thenReturn(
      const AuthUser(
        uid: 'doctor-1',
        email: 'ada@example.com',
        emailVerified: true,
      ),
    );
    when(() => getProfile('doctor-1'))
        .thenAnswer((_) async => const Right(profile));

    final provider = ProfileProviderGlobal(
      getProfileUseCase: getProfile,
      updateProfileUseCase: _MockUpdateProfile(),
      getSpecializationOptionsUseCase: _MockGetSpecializationOptions(),
      authProvider: authProvider,
    );
    late BuildContext context;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (buildContext) {
            context = buildContext;
            return const Scaffold();
          },
        ),
      ),
    );

    await provider.loadUserData(context);
    expect(provider.isLoading, isFalse);
    expect(provider.nameController.text, 'Dr Ada Lovelace');
    expect(provider.emailController.text, 'ada@example.com');
    expect(provider.selectedSpecialization, 'Cardiology');

    provider.toggleEditMode(context);
    provider.nameController.text = 'Dr Ada Byron';
    expect(provider.isEditing, isTrue);
    expect(provider.hasChanges, isTrue);

    provider.dispose();
  });
}
