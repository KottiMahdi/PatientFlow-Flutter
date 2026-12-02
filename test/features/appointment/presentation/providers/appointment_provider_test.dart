import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/entities/appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/repositories/appointment_repository.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/add_appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/delete_appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/get_appointments.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/update_appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/presentation/providers/appointment_provider.dart';

class _UnusedAppointmentRepository implements AppointmentRepository {
  @override
  Future<Either<Failure, List<AppointmentEntity>>> getAppointments(
          DateTime date) async =>
      const Right([]);

  @override
  Future<Either<Failure, bool>> addAppointment(
          AppointmentEntity appointment) async =>
      const Right(true);

  @override
  Future<Either<Failure, bool>> updateAppointment(AppointmentEntity appointment,
          String oldPatientName, String oldDate) async =>
      const Right(true);

  @override
  Future<Either<Failure, bool>> deleteAppointment(String appointmentId) async =>
      const Right(true);
}

class _GetAppointments extends GetAppointments {
  _GetAppointments(this.handler) : super(_UnusedAppointmentRepository());

  Future<Either<Failure, List<AppointmentEntity>>> Function(DateTime date)
      handler;
  int callCount = 0;
  DateTime? lastDate;

  @override
  Future<Either<Failure, List<AppointmentEntity>>> call(DateTime date) {
    callCount++;
    lastDate = date;
    return handler(date);
  }
}

class _AddAppointment extends AddAppointment {
  _AddAppointment(this.handler) : super(_UnusedAppointmentRepository());

  Future<Either<Failure, bool>> Function(AppointmentEntity appointment) handler;
  AppointmentEntity? addedAppointment;

  @override
  Future<Either<Failure, bool>> call(AppointmentEntity appointment) {
    addedAppointment = appointment;
    return handler(appointment);
  }
}

class _UpdateAppointment extends UpdateAppointment {
  _UpdateAppointment() : super(_UnusedAppointmentRepository());
}

class _DeleteAppointment extends DeleteAppointment {
  _DeleteAppointment() : super(_UnusedAppointmentRepository());
}

void main() {
  late _GetAppointments getAppointments;
  late _AddAppointment addAppointment;
  late AppointmentProviderGlobal provider;

  setUp(() {
    getAppointments = _GetAppointments((_) async => const Right([]));
    addAppointment = _AddAppointment((_) async => const Right(true));
    provider = AppointmentProviderGlobal(
      getAppointmentsUseCase: getAppointments,
      addAppointmentUseCase: addAppointment,
      updateAppointmentUseCase: _UpdateAppointment(),
      deleteAppointmentUseCase: _DeleteAppointment(),
    );
  });

  test('fetches appointments for selected date and clears loading', () async {
    const appointment = AppointmentEntity(
      documentId: 'appointment-1',
      userId: 'doctor-1',
      patientName: 'Sam Patient',
      date: '16/11/2026',
      time: '09:30',
      reason: 'Consultation',
    );
    getAppointments.handler = (_) async => const Right([appointment]);
    final selectedDate = DateTime(2026, 11, 16);

    provider.setSelectedDate(selectedDate);
    expect(provider.isLoading, isTrue);
    await Future<void>.delayed(Duration.zero);

    expect(provider.selectedDate, selectedDate);
    expect(getAppointments.lastDate, selectedDate);
    expect(provider.appointmentList, [appointment]);
    expect(provider.isLoading, isFalse);
    expect(provider.isManualDateSelection, isTrue);
  });

  test('successful add creates appointment and reloads the list', () async {
    final result = await provider.addAppointment(
      patientName: 'Sam Patient',
      date: '16/11/2026',
      time: '09:30',
      reason: 'Consultation',
      userId: 'doctor-1',
    );

    expect(result, isTrue);
    expect(addAppointment.addedAppointment?.patientName, 'Sam Patient');
    expect(addAppointment.addedAppointment?.userId, 'doctor-1');
    expect(getAppointments.callCount, 1);
  });

  test('failed add reports false without reloading appointments', () async {
    addAppointment.handler = (_) async => const Left(ServerFailure('offline'));

    final result = await provider.addAppointment(
      patientName: 'Sam Patient',
      date: '16/11/2026',
      time: '09:30',
      reason: 'Consultation',
      userId: 'doctor-1',
    );

    expect(result, isFalse);
    expect(getAppointments.callCount, 0);
  });
}
