import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/entities/waiting_room_patient.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/repositories/waiting_room_repository.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/usecases/add_waiting_room_patient.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/usecases/delete_waiting_room_patient.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/usecases/get_waiting_room_patients.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/usecases/update_patient_status.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/presentation/providers/waiting_room_provider.dart';

class _FakeWaitingRoomRepository implements WaitingRoomRepository {
  final List<WaitingRoomPatient> patients;
  final bool updateSucceeds;
  final bool addSucceeds;

  _FakeWaitingRoomRepository({
    required this.patients,
    this.updateSucceeds = true,
    this.addSucceeds = true,
  });

  @override
  Stream<List<WaitingRoomPatient>> getWaitingRoomPatients(String userId) {
    return Stream.value(patients);
  }

  @override
  Future<Either<Failure, void>> updatePatientStatus(
          String patientId, WaitingRoomStatus newStatus) async =>
      updateSucceeds
          ? const Right(null)
          : const Left(ServerFailure('update failed'));

  @override
  Future<Either<Failure, void>> deleteWaitingRoomPatient(
          String patientId) async =>
      const Right(null);

  @override
  Future<Either<Failure, void>> addWaitingRoomPatient({
    required String userId,
    required String name,
    required String time,
    required String date,
    required WaitingRoomStatus status,
  }) async =>
      addSucceeds ? const Right(null) : const Left(ServerFailure('add failed'));
}

WaitingRoomProviderGlobal _provider(_FakeWaitingRoomRepository repository) {
  return WaitingRoomProviderGlobal(
    getWaitingRoomPatients: GetWaitingRoomPatients(repository),
    updatePatientStatus: UpdatePatientStatus(repository),
    deleteWaitingRoomPatient: DeleteWaitingRoomPatient(repository),
    addWaitingRoomPatient: AddWaitingRoomPatient(repository),
  );
}

WaitingRoomPatient _patient(
  String id,
  String name,
  WaitingRoomStatus status,
  String date,
) {
  return WaitingRoomPatient(
    id: id,
    name: name,
    time: '09:30',
    date: date,
    createdAt: DateTime(2026, 11, 29),
    status: status,
  );
}

void main() {
  test('loads all patients and filters the selected date', () async {
    const today = '29/11/2026';
    final waiting = _patient('1', 'Ada', WaitingRoomStatus.waiting, today);
    final consultation =
        _patient('2', 'Alan', WaitingRoomStatus.inConsultation, '30/11/2026');
    final provider = _provider(_FakeWaitingRoomRepository(
      patients: [waiting, consultation],
    ))
      ..changeDate(DateTime(2026, 11, 29))
      ..init('doctor-1');

    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(provider.isLoading, isFalse);
    expect(provider.waitingCount, 1);
    expect(provider.inConsultationCount, 0);

    provider.changeDate(DateTime(2026, 11, 30));
    expect(provider.inConsultationCount, 1);
  });

  test('optimistic move succeeds and updates status immediately', () async {
    const date = '29/11/2026';
    final patient = _patient('1', 'Ada', WaitingRoomStatus.waiting, date);
    final provider = _provider(_FakeWaitingRoomRepository(patients: [patient]))
      ..changeDate(DateTime(2026, 11, 29))
      ..init('doctor-1');

    await Future<void>.delayed(const Duration(milliseconds: 10));
    await provider.movePatient('1', WaitingRoomStatus.inConsultation);

    expect(provider.waitingCount, 0);
    expect(provider.inConsultationCount, 1);
  });

  test('optimistic move rolls back after repository failure', () async {
    const date = '29/11/2026';
    final patient = _patient('1', 'Ada', WaitingRoomStatus.waiting, date);
    final provider = _provider(_FakeWaitingRoomRepository(
      patients: [patient],
      updateSucceeds: false,
    ))
      ..changeDate(DateTime(2026, 11, 29))
      ..init('doctor-1');

    await Future<void>.delayed(const Duration(milliseconds: 10));
    await provider.movePatient('1', WaitingRoomStatus.completed);

    expect(provider.waitingCount, 1);
    expect(provider.completedCount, 0);
  });

  test('add success and failure update loading state', () async {
    const date = '29/11/2026';
    final successProvider = _provider(_FakeWaitingRoomRepository(
      patients: const [],
    ))
      ..changeDate(DateTime(2026, 11, 29))
      ..init('doctor-1');

    expect(
        await successProvider.addPatient(
          userId: 'doctor-1',
          name: 'Ada',
          time: '09:30',
          date: date,
          status: WaitingRoomStatus.waiting,
        ),
        isTrue);
    expect(successProvider.isLoading, isFalse);
    expect(successProvider.waitingCount, 1);
    expect(successProvider.allPatients.single.name, 'Ada');

    final failureProvider = _provider(_FakeWaitingRoomRepository(
      patients: const [],
      addSucceeds: false,
    ))
      ..init('doctor-1');

    expect(
        await failureProvider.addPatient(
          userId: 'doctor-1',
          name: 'Ada',
          time: '09:30',
          date: date,
          status: WaitingRoomStatus.waiting,
        ),
        isFalse);
    expect(failureProvider.isLoading, isFalse);
  });

  test('delete patient completes without throwing', () async {
    final patient = _patient(
      '1',
      'Ada',
      WaitingRoomStatus.waiting,
      '29/11/2026',
    );
    final provider = _provider(_FakeWaitingRoomRepository(patients: [patient]))
      ..init('doctor-1');

    await Future<void>.delayed(const Duration(milliseconds: 10));
    await provider.deletePatient('1');

    expect(provider.allPatients, isEmpty);
  });
}
