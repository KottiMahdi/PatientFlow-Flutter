import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/entities/appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/repositories/appointment_repository.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/add_appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/delete_appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/get_appointments.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/update_appointment.dart';

class _FakeAppointmentRepository implements AppointmentRepository {
  @override
  Future<Either<Failure, List<AppointmentEntity>>> getAppointments(
          DateTime date) async =>
      Right([
        AppointmentEntity(
          documentId: 'a1',
          userId: 'doctor-1',
          patientName: 'Ada Lovelace',
          date: '29/11/2026',
          time: '09:30',
          reason: 'Consultation',
        ),
      ]);

  @override
  Future<Either<Failure, bool>> addAppointment(AppointmentEntity appointment) async =>
      const Right(true);

  @override
  Future<Either<Failure, bool>> updateAppointment(
          AppointmentEntity appointment,
          String oldPatientName,
          String oldDate) async =>
      const Right(true);

  @override
  Future<Either<Failure, bool>> deleteAppointment(String appointmentId) async =>
      const Right(true);
}

void main() {
  late _FakeAppointmentRepository repository;

  setUp(() {
    repository = _FakeAppointmentRepository();
  });

  test('gets appointments for a date', () async {
    final result = await GetAppointments(repository)(DateTime(2026, 11, 29));

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (appointments) {
      expect(appointments, hasLength(1));
      expect(appointments.first.patientName, 'Ada Lovelace');
    });
  });

  test('adds an appointment', () async {
    const appointment = AppointmentEntity(
      documentId: 'a1',
      userId: 'doctor-1',
      patientName: 'Ada Lovelace',
      date: '29/11/2026',
      time: '09:30',
      reason: 'Consultation',
    );

    final result = await AddAppointment(repository)(appointment);

    expect(result.isRight(), isTrue);
  });

  test('updates an appointment with old identity fields', () async {
    const appointment = AppointmentEntity(
      documentId: 'a1',
      userId: 'doctor-1',
      patientName: 'Ada Byron',
      date: '30/11/2026',
      time: '10:00',
      reason: 'Follow-up',
    );

    final result = await UpdateAppointment(repository)(UpdateAppointmentParams(
      appointment: appointment,
      oldPatientName: 'Ada Lovelace',
      oldDate: '29/11/2026',
    ));

    expect(result.isRight(), isTrue);
  });

  test('deletes an appointment by document id', () async {
    final result = await DeleteAppointment(repository)('a1');

    expect(result.isRight(), isTrue);
  });
}
