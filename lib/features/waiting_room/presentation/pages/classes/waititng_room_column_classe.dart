import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/domain/entities/waiting_room_patient.dart';
import 'package:management_cabinet_medical_mobile/features/waiting_room/presentation/providers/waiting_room_provider.dart';
import '../delete_page.dart';

class WaitingRoomColumn extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<WaitingRoomPatient> patients;
  final Future<void> Function(WaitingRoomPatient) onPatientMove;
  final Future<void> Function(WaitingRoomPatient) onPatientDropped;
  final WaitingRoomStatus targetStatus;

  const WaitingRoomColumn({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.patients,
    required this.onPatientMove,
    required this.onPatientDropped,
    required this.targetStatus,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(screenWidth * 0.04),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            spreadRadius: 2,
            blurRadius: screenWidth * 0.03,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: DragTarget<WaitingRoomPatient>(
        onAcceptWithDetails: (details) => onPatientDropped(details.data),
        builder: (context, candidateData, rejectedData) {
          return LayoutBuilder(
            builder: (context, constraints) {
              return Column(
                children: [
                  _buildHeader(screenWidth, screenHeight),
                  if (constraints.maxHeight.isFinite)
                    Expanded(
                      child: _buildPatientList(
                        context,
                        screenWidth,
                        screenHeight,
                        candidateData.isNotEmpty,
                        boundedHeight: true,
                      ),
                    )
                  else
                    _buildPatientList(
                      context,
                      screenWidth,
                      screenHeight,
                      candidateData.isNotEmpty,
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeader(double screenWidth, double screenHeight) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: (screenWidth * 0.05).clamp(0.0, 20.0).toDouble(),
        vertical: (screenHeight * 0.02).clamp(0.0, 12.0).toDouble(),
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.withValues(alpha: 0.8)],
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(screenWidth * 0.04),
          topRight: Radius.circular(screenWidth * 0.04),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              children: [
                Icon(
                  icon,
                  color: Colors.white,
                  size: (screenWidth * 0.06).clamp(0.0, 24.0).toDouble(),
                ),
                SizedBox(
                    width: (screenWidth * 0.03).clamp(0.0, 12.0).toDouble()),
                Flexible(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize:
                          (screenWidth * 0.04).clamp(0.0, 18.0).toDouble(),
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: (screenWidth * 0.03).clamp(0.0, 12.0).toDouble(),
              vertical: (screenHeight * 0.005).clamp(0.0, 4.0).toDouble(),
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(screenWidth * 0.1),
            ),
            child: Text(
              '${patients.length}',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: (screenWidth * 0.04).clamp(0.0, 18.0).toDouble(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientList(BuildContext context, double screenWidth,
      double screenHeight, bool isAccepting,
      {bool boundedHeight = false}) {
    if (patients.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(screenWidth * 0.05),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.not_interested,
                  size: screenWidth * 0.15,
                  color: Colors.grey.withValues(alpha: 0.5)),
              SizedBox(height: screenHeight * 0.02),
              Text(
                'No patients available',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: screenWidth * 0.04,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final patientCards = Padding(
      padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
      child: Column(
        children: patients.map((patient) {
          return LongPressDraggable<WaitingRoomPatient>(
            data: patient,
            feedback: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(screenWidth * 0.04),
              child: Container(
                constraints: BoxConstraints(maxWidth: screenWidth * 0.8),
                padding: EdgeInsets.all(screenWidth * 0.04),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(screenWidth * 0.04),
                  border: Border.all(
                    color: color.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.1),
                      radius: screenWidth * 0.06,
                      child: Icon(Icons.person,
                          color: color, size: screenWidth * 0.06),
                    ),
                    SizedBox(width: screenWidth * 0.04),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            patient.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: screenWidth * 0.04,
                            ),
                          ),
                          Text(
                            'Time: ${patient.time}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: screenWidth * 0.035,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            childWhenDragging: Container(
              margin: EdgeInsets.symmetric(
                horizontal: (screenWidth * 0.04).clamp(0.0, 16.0).toDouble(),
                vertical: (screenHeight * 0.01).clamp(0.0, 8.0).toDouble(),
              ),
              height: screenHeight * 0.1,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(screenWidth * 0.04),
                border: Border.all(
                  color: Colors.grey.withValues(alpha: 0.2),
                  width: 2,
                ),
              ),
              child: Center(
                child: Text(
                  'Moving...',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: screenWidth * 0.04,
                  ),
                ),
              ),
            ),
            child: Card(
              margin: EdgeInsets.symmetric(
                horizontal: (screenWidth * 0.04).clamp(0.0, 16.0).toDouble(),
                vertical: (screenHeight * 0.01).clamp(0.0, 8.0).toDouble(),
              ),
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(screenWidth * 0.04),
                side: BorderSide(
                  color: color.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.all(
                    (screenWidth * 0.02).clamp(0.0, 8.0).toDouble()),
                child: _buildPatientTile(patient, context),
              ),
            ),
          );
        }).toList(),
      ),
    );

    return Stack(
      fit: boundedHeight ? StackFit.expand : StackFit.loose,
      children: [
        if (boundedHeight)
          SingleChildScrollView(child: patientCards)
        else
          patientCards,
        if (isAccepting)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(screenWidth * 0.04),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPatientTile(WaitingRoomPatient patient, BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final leadingSize = (screenWidth * 0.1).clamp(32.0, 44.0).toDouble();
    final contentPadding = (screenWidth * 0.02).clamp(4.0, 8.0).toDouble();
    final titleFontSize = (screenWidth * 0.04).clamp(14.0, 18.0).toDouble();
    final subtitleFontSize = (screenWidth * 0.035).clamp(12.0, 14.0).toDouble();

    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: contentPadding,
        vertical: (screenHeight * 0.005).clamp(0.0, 4.0).toDouble(),
      ),
      minLeadingWidth: leadingSize,
      horizontalTitleGap: contentPadding,
      leading: Container(
        width: leadingSize,
        height: leadingSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              color.withValues(alpha: 0.1),
              color.withValues(alpha: 0.2)
            ],
          ),
        ),
        child: Icon(Icons.person, color: color, size: leadingSize * 0.7),
      ),
      title: Text(
        patient.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: titleFontSize),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.access_time, size: subtitleFontSize),
              SizedBox(width: contentPadding * 0.25),
              Expanded(
                child: Text(
                  patient.time,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: subtitleFontSize),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Icon(Icons.calendar_today, size: subtitleFontSize),
              SizedBox(width: contentPadding * 0.25),
              Expanded(
                child: Text(
                  patient.date,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: subtitleFontSize),
                ),
              ),
            ],
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (targetStatus != WaitingRoomStatus.completed)
            SizedBox(
              width: 36,
              height: 36,
              child: IconButton(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints:
                    const BoxConstraints.tightFor(width: 36, height: 36),
                icon: Icon(Icons.arrow_forward, color: color, size: 20),
                onPressed: () => onPatientMove(patient),
              ),
            ),
          SizedBox(
            width: 36,
            height: 36,
            child: DeletePatientService.buildDeleteButton(
              context: context,
              patientName: patient.name,
              onDelete: () =>
                  Provider.of<WaitingRoomProviderGlobal>(context, listen: false)
                      .deletePatient(patient.id),
            ),
          ),
        ],
      ),
    );
  }
}
