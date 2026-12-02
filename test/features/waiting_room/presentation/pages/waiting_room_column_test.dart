import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/entities/waiting_room_patient.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/presentation/pages/classes/waititng_room_column_classe.dart';

void main() {
  testWidgets('accepts a dragged appointment on the column header',
      (tester) async {
    final patients = List.generate(
      4,
      (index) => WaitingRoomPatient(
        id: 'patient-$index',
        name: 'Patient $index with a long name',
        time: '10:30 AM',
        date: '29/11/2026',
        createdAt: DateTime(2026, 11, 29),
        status: WaitingRoomStatus.appointments,
      ),
    );
    WaitingRoomPatient? droppedPatient;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 280,
              child: WaitingRoomColumn(
                title: 'Waiting',
                icon: Icons.access_time,
                color: Colors.green,
                patients: patients,
                onPatientMove: (_) async {},
                onPatientDropped: (patient) async {
                  droppedPatient = patient;
                },
                targetStatus: WaitingRoomStatus.waiting,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Patient 0 with a long name')),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(tester.getCenter(find.text('Waiting')));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(droppedPatient?.id, 'patient-0');
    expect(tester.takeException(), isNull);
  });
}
