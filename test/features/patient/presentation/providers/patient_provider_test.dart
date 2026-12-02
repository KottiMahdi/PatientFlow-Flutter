import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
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

class _FakePatientRepository implements PatientRepository {
  final List<PatientEntity> patients;
  bool allowAdd;
  bool allowUpdate;
  bool allowDelete;

  _FakePatientRepository({
    this.patients = const [],
    this.allowAdd = true,
    this.allowUpdate = true,
    this.allowDelete = true,
  });

  @override
  Future<Either<Failure, bool>> addPatient(PatientEntity patient) async =>
      allowAdd ? const Right(true) : const Left(ServerFailure('add failed'));

  @override
  Future<Either<Failure, bool>> deletePatient(String patientId) async =>
      allowDelete ? const Right(true) : const Left(ServerFailure('delete failed'));

  @override
  Future<Either<Failure, bool>> updatePatient(PatientEntity patient) async =>
      allowUpdate ? const Right(true) : const Left(ServerFailure('update failed'));

  @override
  Future<Either<Failure, List<PatientEntity>>> getPatients() async =>
      Right(patients);

  @override
  Future<Either<Failure, List<String>>> getDropdownOptions(String document) async {
    if (document == 'specialization') {
      return const Right(['Cardiology', 'Pediatrics']);
    }
    return const Right([]);
  }

  @override
  Future<Either<Failure, Map<String, List<String>>>> fetchPatientAntecedents(
          String patientId) async =>
      const Right({'Antécédents médicaux': ['Diabetes']});

  @override
  Future<Either<Failure, bool>> savePatientAntecedents(
          String patientId, Map<String, List<String>> categoryItems) async =>
      const Right(true);

  @override
  Future<Either<Failure, List<String>>> getAntecedentsOptions(
          String document) async =>
      const Right(['Diabetes', 'Hypertension']);
}

PatientEntity _patient(String id, String name, String prenom) {
  return PatientEntity(
    id: id,
    name: name,
    prenom: prenom,
    cin: '',
    age: '30',
    dateNaiss: '',
    codePostal: '',
    numeroAssurance: '',
    adresse: '',
    ville: '',
    tel: '',
    telWhatsApp: '',
    email: '',
    dernierRdv: '',
    prochainRdv: '',
    pays: '',
    adressePar: '',
  );
}

PatientProviderGlobal _provider(_FakePatientRepository repository) {
  return PatientProviderGlobal(
    getPatientsUseCase: GetPatients(repository),
    addPatientUseCase: AddPatient(repository),
    updatePatientUseCase: UpdatePatient(repository),
    deletePatientUseCase: DeletePatient(repository),
    getDropdownOptionsUseCase: GetDropdownOptions(repository),
    fetchPatientAntecedentsUseCase: FetchPatientAntecedents(repository),
    savePatientAntecedentsUseCase: SavePatientAntecedents(repository),
    getAntecedentsOptionsUseCase: GetAntecedentsOptions(repository),
  );
}

void main() {
  test('fetches patients and filters by full name', () async {
    final ada = _patient('1', 'Lovelace', 'Ada');
    final alan = _patient('2', 'Turing', 'Alan');
    final provider = _provider(_FakePatientRepository(patients: [ada, alan]));

    await provider.fetchPatients();

    expect(provider.patients, [ada, alan]);
    expect(provider.isLoading, isFalse);

    provider.setSearchQuery('lovelace ada');
    expect(provider.filteredPatients, [ada]);

    provider.setSearchQuery('');
    expect(provider.filteredPatients, [ada, alan]);
  });

  test('add and update patient return success and refresh the list', () async {
    final patient = _patient('1', 'Lovelace', 'Ada');
    final provider = _provider(_FakePatientRepository(patients: [patient]));

    expect(await provider.addPatient(patient), isTrue);
    expect(await provider.updatePatient(patient), isTrue);
    expect(provider.patients, [patient]);
  });

  test('failed patient mutations return false', () async {
    final patient = _patient('1', 'Lovelace', 'Ada');
    final provider = _provider(_FakePatientRepository(
      allowAdd: false,
      allowUpdate: false,
      allowDelete: false,
    ));

    expect(await provider.addPatient(patient), isFalse);
    expect(await provider.updatePatient(patient), isFalse);
    expect(await provider.deletePatient('1'), isFalse);
  });

  test('loads dropdown, antecedent, and antecedent-option data', () async {
    final provider = _provider(_FakePatientRepository());

    expect(await provider.getDropdownOptions('specialization'),
        ['Cardiology', 'Pediatrics']);
    expect(await provider.fetchPatientAntecedents('1'),
        {'Antécédents médicaux': ['Diabetes']});
    expect(await provider.savePatientAntecedents(
      '1',
      {'Antécédents médicaux': ['Diabetes']},
    ), isTrue);
    expect(await provider.getAntecedentsOptions('medicaux'),
        ['Diabetes', 'Hypertension']);
  });

  test('getPatientById and document-key helpers work', () async {
    final patient = _patient('1', 'Lovelace', 'Ada');
    final provider = _provider(_FakePatientRepository(patients: [patient]));
    await provider.fetchPatients();

    expect(provider.getPatientById('1').id, '1');
    expect(provider.getPatientById('missing').id, isEmpty);
    expect(provider.getDocumentKey('Antécédents médicaux'), 'medicaux');
    expect(provider.getDocumentKey('Unknown'), '');
  });
}
