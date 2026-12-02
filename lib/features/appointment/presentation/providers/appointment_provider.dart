import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/entities/appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/get_appointments.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/add_appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/update_appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/usecases/delete_appointment.dart';

class AppointmentProviderGlobal extends ChangeNotifier {
  final GetAppointments getAppointmentsUseCase;
  final AddAppointment addAppointmentUseCase;
  final UpdateAppointment updateAppointmentUseCase;
  final DeleteAppointment deleteAppointmentUseCase;

  AppointmentProviderGlobal({
    required this.getAppointmentsUseCase,
    required this.addAppointmentUseCase,
    required this.updateAppointmentUseCase,
    required this.deleteAppointmentUseCase,
  });

  List<AppointmentEntity> _appointmentList = [];
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  bool _isManualDateSelection = false;
  String? _errorMessage;
  int _fetchRequestId = 0;

  // Getters
  List<AppointmentEntity> get appointmentList => _appointmentList;
  DateTime get selectedDate => _selectedDate;
  bool get isLoading => _isLoading;
  bool get isManualDateSelection => _isManualDateSelection;
  String? get errorMessage => _errorMessage;

  // Set selected date and notify listeners
  void setSelectedDate(DateTime date, {bool isManual = true}) {
    _selectedDate = DateUtils.dateOnly(date);
    _isManualDateSelection = isManual;
    notifyListeners();
    fetchAppointments(); // Refresh data with new date
  }

  // Reset date to today
  void resetToToday() {
    _selectedDate = DateUtils.dateOnly(DateTime.now());
    _isManualDateSelection = false;
    notifyListeners();
    fetchAppointments();
  }

  // Fetch appointments from Firestore
  Future<void> fetchAppointments() async {
    final requestId = ++_fetchRequestId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await getAppointmentsUseCase(_selectedDate);
      if (requestId != _fetchRequestId) return;

      result.fold(
        (failure) {
          debugPrint('Error fetching appointments: ${failure.message}');
          _appointmentList = [];
          _errorMessage = failure.message;
        },
        (appointments) {
          _appointmentList = appointments;
          _errorMessage = null;
        },
      );
    } catch (error, stackTrace) {
      if (requestId == _fetchRequestId) {
        debugPrint('Error fetching appointments: $error');
        debugPrintStack(stackTrace: stackTrace);
        _appointmentList = [];
        _errorMessage = error.toString();
      }
    } finally {
      if (requestId == _fetchRequestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // Add new appointment
  Future<bool> addAppointment({
    required String patientName,
    required String date,
    required String time,
    required String reason,
    required String userId,
  }) async {
    final appointment = AppointmentEntity(
      documentId: '', // Will be assigned by Firestore
      userId: userId,
      patientName: patientName,
      date: date,
      time: time,
      reason: reason,
    );

    final result = await addAppointmentUseCase(appointment);

    final added = result.fold(
      (failure) {
        debugPrint("Error adding appointment: ${failure.message}");
        return false;
      },
      (success) => success,
    );
    if (!added) return false;
    try {
      final parsedDate = DateFormat('d/M/yyyy').parseStrict(date);
      _selectedDate = DateUtils.dateOnly(parsedDate);
      _isManualDateSelection = true;
    } catch (_) {
      // Keep the existing selected date if repository data contains a legacy
      // date format; the fetch will still use the provider date.
    }
    await fetchAppointments();
    return true;
  }

  // Update existing appointment
  Future<bool> updateAppointment({
    required String documentId,
    required String patientName,
    required String date,
    required String time,
    required String reason,
    required String oldPatientName,
    required String oldDate,
    required String userId,
  }) async {
    final appointment = AppointmentEntity(
      documentId: documentId,
      userId: userId,
      patientName: patientName,
      date: date,
      time: time,
      reason: reason,
    );

    final result = await updateAppointmentUseCase(UpdateAppointmentParams(
      appointment: appointment,
      oldPatientName: oldPatientName,
      oldDate: oldDate,
    ));

    final updated = result.fold(
      (failure) {
        debugPrint("Error updating appointment: ${failure.message}");
        return false;
      },
      (success) => success,
    );
    if (!updated) return false;
    try {
      final parsedDate = DateFormat('d/M/yyyy').parseStrict(date);
      _selectedDate = DateUtils.dateOnly(parsedDate);
      _isManualDateSelection = true;
    } catch (_) {
      // Preserve the current date for legacy date values.
    }
    await fetchAppointments();
    return true;
  }

  // Delete appointment
  Future<bool> deleteAppointment(String appointmentId) async {
    final result = await deleteAppointmentUseCase(appointmentId);

    final deleted = result.fold(
      (failure) {
        debugPrint("Error deleting appointment: ${failure.message}");
        return false;
      },
      (success) => success,
    );
    if (!deleted) return false;
    await fetchAppointments();
    return true;
  }

  // For compatibility with old code if needed
  void refreshUI() {
    notifyListeners();
  }
}
