import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/entities/waiting_room_patient.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/usecases/get_waiting_room_patients.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/usecases/update_patient_status.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/usecases/delete_waiting_room_patient.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/usecases/add_waiting_room_patient.dart';

class WaitingRoomProviderGlobal with ChangeNotifier {
  final GetWaitingRoomPatients getWaitingRoomPatients;
  final UpdatePatientStatus updatePatientStatus;
  final DeleteWaitingRoomPatient deleteWaitingRoomPatient;
  final AddWaitingRoomPatient addWaitingRoomPatient;

  bool _isLoading = true;
  List<WaitingRoomPatient> _allPatients = [];
  DateTime _selectedDate = DateTime.now();
  String _formattedDate = '';
  String? _errorMessage;
  StreamSubscription<List<WaitingRoomPatient>>? _patientsSubscription;
  String? _subscribedUserId;
  int _subscriptionVersion = 0;
  final Map<String, int> _moveVersions = {};

  WaitingRoomProviderGlobal({
    required this.getWaitingRoomPatients,
    required this.updatePatientStatus,
    required this.deleteWaitingRoomPatient,
    required this.addWaitingRoomPatient,
  }) {
    _formattedDate = DateFormat('d/M/yyyy').format(_selectedDate);
  }

  // Getters
  bool get isLoading => _isLoading;
  List<WaitingRoomPatient> get allPatients => _allPatients;
  DateTime get selectedDate => _selectedDate;
  String get formattedDate => _formattedDate;
  String? get errorMessage => _errorMessage;

  List<WaitingRoomPatient> get waitingPatients => _allPatients
      .where((p) =>
          p.status == WaitingRoomStatus.waiting && p.date == _formattedDate)
      .toList();

  List<WaitingRoomPatient> get inConsultationPatients => _allPatients
      .where((p) =>
          p.status == WaitingRoomStatus.inConsultation &&
          p.date == _formattedDate)
      .toList();

  List<WaitingRoomPatient> get completedPatients => _allPatients
      .where((p) =>
          p.status == WaitingRoomStatus.completed && p.date == _formattedDate)
      .toList();

  List<WaitingRoomPatient> get appointmentsPatients => _allPatients
      .where((p) =>
          p.status == WaitingRoomStatus.appointments &&
          p.date == _formattedDate)
      .toList();

  int get waitingCount => waitingPatients.length;
  int get inConsultationCount => inConsultationPatients.length;
  int get completedCount => completedPatients.length;

  // Methods
  void init(String userId) {
    if (_subscribedUserId == userId && _patientsSubscription != null) {
      return;
    }

    _subscribedUserId = userId;
    final subscriptionVersion = ++_subscriptionVersion;
    _allPatients = [];
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    _patientsSubscription?.cancel();

    try {
      _patientsSubscription = getWaitingRoomPatients(userId).timeout(
        const Duration(seconds: 10),
        onTimeout: (sink) {
          debugPrint('Timeout waiting for waiting room patients data');
          sink.close();
          if (subscriptionVersion == _subscriptionVersion) {
            _isLoading = false;
            _errorMessage = 'Waiting room request timed out';
            _patientsSubscription = null;
            notifyListeners();
          }
        },
      ).listen(
        (patients) {
          if (subscriptionVersion != _subscriptionVersion) return;
          _allPatients = patients.map((patient) {
            final operationVersion = _moveVersions[patient.id];
            if (operationVersion == null) return patient;
            final index =
                _allPatients.indexWhere((local) => local.id == patient.id);
            if (index == -1) return patient;
            final localStatus = _allPatients[index].status;
            if (patient.status == localStatus) {
              _moveVersions.remove(patient.id);
              return patient;
            }
            return patient.copyWith(status: localStatus);
          }).toList();
          _isLoading = false;
          _errorMessage = null;
          notifyListeners();
        },
        onError: (error) {
          if (subscriptionVersion != _subscriptionVersion) return;
          debugPrint('Error listening to waiting room patients: $error');
          _isLoading = false;
          _errorMessage = error.toString();
          _patientsSubscription = null;
          notifyListeners();
        },
        onDone: () {
          if (subscriptionVersion == _subscriptionVersion) {
            _patientsSubscription = null;
            if (_isLoading) {
              _isLoading = false;
              notifyListeners();
            }
          }
        },
      );
    } catch (e) {
      if (subscriptionVersion != _subscriptionVersion) return;
      debugPrint('Error initializing waiting room: $e');
      _isLoading = false;
      _errorMessage = e.toString();
      _patientsSubscription = null;
      notifyListeners();
    }
  }

  void changeDate(DateTime newDate) {
    _selectedDate = DateUtils.dateOnly(newDate);
    _formattedDate = DateFormat('d/M/yyyy').format(_selectedDate);
    notifyListeners();
  }

  Future<bool> movePatient(
      String patientId, WaitingRoomStatus newStatus) async {
    final idx = _allPatients.indexWhere((p) => p.id == patientId);
    if (idx == -1) return false;

    final currentPatient = _allPatients[idx];
    if (currentPatient.status == newStatus) return true;

    final operationVersion = (_moveVersions[patientId] ?? 0) + 1;
    _moveVersions[patientId] = operationVersion;
    final oldPatient = _allPatients[idx];
    _allPatients[idx] = oldPatient.copyWith(status: newStatus);
    notifyListeners();

    void rollbackMove() {
      if (_moveVersions[patientId] != operationVersion) return;
      final currentIndex =
          _allPatients.indexWhere((patient) => patient.id == patientId);
      if (currentIndex != -1) {
        _allPatients[currentIndex] = oldPatient;
        notifyListeners();
      }
      _moveVersions.remove(patientId);
    }

    try {
      final result = await updatePatientStatus(patientId, newStatus);
      return result.fold(
        (failure) {
          debugPrint('Error moving patient: $failure');
          rollbackMove();
          return false;
        },
        (_) {
          // Keep the optimistic version until the stream reports the same
          // status. This prevents a stale snapshot from reverting the UI.
          return true;
        },
      );
    } catch (error, stackTrace) {
      debugPrint('Error moving patient: $error');
      debugPrintStack(stackTrace: stackTrace);
      rollbackMove();
      return false;
    }
  }

  Future<bool> deletePatient(String patientId) async {
    try {
      final result = await deleteWaitingRoomPatient(patientId);
      return result.fold(
        (failure) {
          debugPrint('Error deleting patient: $failure');
          return false;
        },
        (_) {
          final index =
              _allPatients.indexWhere((patient) => patient.id == patientId);
          if (index != -1) {
            _allPatients.removeAt(index);
            notifyListeners();
          }
          return true;
        },
      );
    } catch (error, stackTrace) {
      debugPrint('Error deleting patient: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    }
  }

  Future<bool> addPatient({
    required String userId,
    required String name,
    required String time,
    required String date,
    required WaitingRoomStatus status,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await addWaitingRoomPatient(AddPatientParams(
        userId: userId,
        name: name,
        time: time,
        date: date,
        status: status,
      ));

      return result.fold(
        (failure) {
          debugPrint('Error adding patient: $failure');
          return false;
        },
        (_) {
          final localPatient = WaitingRoomPatient(
            id: 'local-${DateTime.now().microsecondsSinceEpoch}',
            name: name,
            time: time,
            date: date,
            createdAt: DateTime.now(),
            status: status,
          );
          _allPatients = [..._allPatients, localPatient];
          _errorMessage = null;
          notifyListeners();
          return true;
        },
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscriptionVersion++;
    _patientsSubscription?.cancel();
    super.dispose();
  }
}
