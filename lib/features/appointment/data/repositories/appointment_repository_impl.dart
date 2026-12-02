import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:management_cabinet_medical_mobile/core/error/failures.dart';
import 'package:management_cabinet_medical_mobile/core/utils/time_utils.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/data/models/appointment_model.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/entities/appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/domain/repositories/appointment_repository.dart';

class AppointmentRepositoryImpl implements AppointmentRepository {
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  AppointmentRepositoryImpl({required this.firestore, required this.auth});

  @override
  Future<Either<Failure, List<AppointmentEntity>>> getAppointments(
      DateTime date) async {
    try {
      final user = auth.currentUser;
      if (user == null) {
        return const Left(ServerFailure('User not authenticated'));
      }

      final snapshot = await firestore
          .collection('appointments')
          .where('id', isEqualTo: user.uid)
          .get();

      final dateString = DateFormat('d/M/yyyy').format(date);
      final appointments = snapshot.docs
          .map((doc) => AppointmentModel.fromMap(doc.data(), doc.id))
          .where((appointment) => appointment.date == dateString)
          .toList()
        ..sort((left, right) => compareTimeOfDayStrings(left.time, right.time));

      return Right(appointments);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> addAppointment(
      AppointmentEntity appointment) async {
    try {
      final user = auth.currentUser;
      if (user == null) {
        return const Left(ServerFailure('User not authenticated'));
      }

      final appointmentRef = firestore.collection('appointments').doc();
      final waitingRoomRef = firestore.collection('waiting_room').doc();
      final appointmentData = AppointmentModel.fromEntity(appointment).toMap()
        ..['id'] = user.uid
        ..['patientName'] = appointment.patientName.trim()
        ..['waitingRoomId'] = waitingRoomRef.id;
      final batch = firestore.batch()
        ..set(appointmentRef, appointmentData)
        ..set(waitingRoomRef, {
          'name': appointment.patientName.trim(),
          'time': appointment.time,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'appointments',
          'date': appointment.date,
          'userId': user.uid,
          'appointmentId': appointmentRef.id,
        });

      await batch.commit();
      return const Right(true);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> updateAppointment(
    AppointmentEntity appointment,
    String oldPatientName,
    String oldDate,
  ) async {
    try {
      final user = auth.currentUser;
      if (user == null) {
        return const Left(ServerFailure('User not authenticated'));
      }

      final appointmentRef =
          firestore.collection('appointments').doc(appointment.documentId);
      final appointmentSnapshot = await appointmentRef.get();
      final existingData = appointmentSnapshot.data();
      if (existingData == null || existingData['id'] != user.uid) {
        return const Left(ServerFailure('Appointment not found'));
      }

      final waitingRoomCollection = firestore.collection('waiting_room');
      final entriesToUpdate = <DocumentReference<Map<String, dynamic>>>[];
      final waitingRoomId = existingData['waitingRoomId'];
      if (waitingRoomId is String && waitingRoomId.isNotEmpty) {
        final waitingRoomSnapshot =
            await waitingRoomCollection.doc(waitingRoomId).get();
        final waitingRoomData = waitingRoomSnapshot.data();
        if (waitingRoomData != null &&
            waitingRoomData['userId'] == user.uid &&
            waitingRoomData['appointmentId'] == appointment.documentId) {
          entriesToUpdate.add(waitingRoomSnapshot.reference);
        }
      }

      if (entriesToUpdate.isEmpty) {
        final waitingRoomSnapshot = await waitingRoomCollection
            .where('userId', isEqualTo: user.uid)
            .get();
        final linkedMatches = waitingRoomSnapshot.docs.where((doc) {
          final data = doc.data();
          return data['appointmentId'] == appointment.documentId;
        }).toList();
        final legacyMatches = linkedMatches.isNotEmpty
            ? linkedMatches
            : waitingRoomSnapshot.docs.where((doc) {
                final data = doc.data();
                return data['appointmentId'] == null &&
                    data['name'] ==
                        (existingData['patientName'] ?? '').toString().trim() &&
                    data['date'] == (existingData['date'] ?? '').toString() &&
                    data['time'] == (existingData['time'] ?? '').toString();
              }).toList();

        if (legacyMatches.length > 1) {
          return const Left(ServerFailure(
              'Unable to safely identify the waiting-room entry'));
        }
        entriesToUpdate.addAll(legacyMatches.map((doc) => doc.reference));
      }

      final appointmentData = AppointmentModel.fromEntity(appointment).toMap()
        ..['id'] = user.uid
        ..['patientName'] = appointment.patientName.trim();
      if (entriesToUpdate.length == 1) {
        appointmentData['waitingRoomId'] = entriesToUpdate.single.id;
      }
      final batch = firestore.batch()..update(appointmentRef, appointmentData);

      for (final entry in entriesToUpdate) {
        batch.update(entry, {
          'name': appointment.patientName.trim(),
          'time': appointment.time,
          'date': appointment.date,
          'appointmentId': appointment.documentId,
          'waitingRoomId': entry.id,
        });
      }

      await batch.commit();
      return const Right(true);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> deleteAppointment(String appointmentId) async {
    try {
      final user = auth.currentUser;
      if (user == null) {
        return const Left(ServerFailure('User not authenticated'));
      }

      final appointmentRef =
          firestore.collection('appointments').doc(appointmentId);
      final appointmentSnapshot = await appointmentRef.get();
      final appointmentData = appointmentSnapshot.data();
      if (appointmentData == null || appointmentData['id'] != user.uid) {
        return const Left(ServerFailure('Appointment not found'));
      }

      final waitingRoomCollection = firestore.collection('waiting_room');
      final entriesToDelete = <DocumentReference<Map<String, dynamic>>>[];
      final waitingRoomId = appointmentData['waitingRoomId'];
      if (waitingRoomId is String && waitingRoomId.isNotEmpty) {
        final waitingRoomSnapshot =
            await waitingRoomCollection.doc(waitingRoomId).get();
        final waitingRoomData = waitingRoomSnapshot.data();
        if (waitingRoomData != null &&
            waitingRoomData['userId'] == user.uid &&
            waitingRoomData['appointmentId'] == appointmentId) {
          entriesToDelete.add(waitingRoomSnapshot.reference);
        }
      }

      if (entriesToDelete.isEmpty) {
        final waitingRoomSnapshot = await waitingRoomCollection
            .where('userId', isEqualTo: user.uid)
            .get();
        final linkedMatches = waitingRoomSnapshot.docs.where((doc) {
          final data = doc.data();
          return data['appointmentId'] == appointmentId;
        }).toList();
        final legacyMatches = linkedMatches.isNotEmpty
            ? linkedMatches
            : waitingRoomSnapshot.docs.where((doc) {
                final data = doc.data();
                return data['appointmentId'] == null &&
                    data['name'] ==
                        (appointmentData['patientName'] ?? '')
                            .toString()
                            .trim() &&
                    data['date'] ==
                        (appointmentData['date'] ?? '').toString() &&
                    data['time'] == (appointmentData['time'] ?? '').toString();
              }).toList();

        if (legacyMatches.length > 1) {
          return const Left(ServerFailure(
              'Unable to safely identify the waiting-room entry'));
        }
        entriesToDelete.addAll(legacyMatches.map((doc) => doc.reference));
      }

      final batch = firestore.batch()..delete(appointmentRef);
      for (final entry in entriesToDelete) {
        batch.delete(entry);
      }

      await batch.commit();
      return const Right(true);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
