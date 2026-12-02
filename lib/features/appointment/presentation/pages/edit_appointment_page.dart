import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:management_cabinet_medical_mobile/features/appointment/domain/entities/appointment.dart';
import 'package:management_cabinet_medical_mobile/features/appointment/presentation/providers/appointment_provider.dart';
import 'package:management_cabinet_medical_mobile/core/utils/time_utils.dart';

class EditAppointmentPage extends StatefulWidget {
  final String documentId;
  final AppointmentEntity appointmentEntity;
  final VoidCallback onAppointmentUpdated;

  const EditAppointmentPage({
    super.key,
    required this.documentId,
    required this.appointmentEntity,
    required this.onAppointmentUpdated,
  });

  @override
  State<EditAppointmentPage> createState() => _EditAppointmentPageState();
}

class _EditAppointmentPageState extends State<EditAppointmentPage> {
  // Controllers for text input fields
  late final TextEditingController _patientNameController;
  late final TextEditingController _reasonController;
  final _formKey = GlobalKey<FormState>();

  // Variables to store selected date and time
  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  // Loading state
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();

    // Initialize controllers with existing appointment data
    _patientNameController =
        TextEditingController(text: widget.appointmentEntity.patientName);
    _reasonController =
        TextEditingController(text: widget.appointmentEntity.reason);

    // Parse existing date from appointment data (DD/MM/YYYY format)
    _parseExistingDate();

    // Parse existing time from appointment data
    _parseExistingTime();
  }

  void _parseExistingDate() {
    try {
      final date = DateFormat('d/M/yyyy')
          .parseStrict(widget.appointmentEntity.date.trim());
      selectedDate = DateUtils.dateOnly(date);
    } catch (e) {
      debugPrint('Error parsing date: $e');
      selectedDate = DateUtils.dateOnly(DateTime.now());
    }
  }

  void _parseExistingTime() {
    try {
      String timeStr = widget.appointmentEntity.time;
      if (timeStr.isNotEmpty) {
        // Handle both 24-hour and 12-hour formats
        TimeOfDay? parsedTime = _parseTimeString(timeStr);
        if (parsedTime != null) {
          selectedTime = parsedTime;
        } else {
          selectedTime = TimeOfDay.now();
        }
      } else {
        selectedTime = TimeOfDay.now();
      }
    } catch (e) {
      debugPrint('Error parsing time: $e');
      selectedTime = TimeOfDay.now();
    }
  }

  TimeOfDay? _parseTimeString(String timeStr) {
    final minutes = timeOfDayToMinutes(timeStr);
    if (minutes == null) return null;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  @override
  void dispose() {
    _patientNameController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  // Function to show date picker dialog
  void _selectDate(BuildContext context) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final existingDate = DateUtils.dateOnly(selectedDate ?? today);
    final maximumDate = today.add(const Duration(days: 365));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: existingDate,
      firstDate: existingDate.isBefore(today) ? existingDate : today,
      lastDate: existingDate.isAfter(maximumDate) ? existingDate : maximumDate,
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  // Time picker function
  void _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null && picked != selectedTime) {
      setState(() => selectedTime = picked);
    }
  }

  // Function to update appointment in Firestore
  Future<void> _updateAppointment() async {
    // Validate required fields
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Prevent multiple simultaneous updates
    if (_isUpdating) {
      return;
    }

    setState(() {
      _isUpdating = true;
    });

    try {
      // Validate that date and time are selected
      if (selectedDate == null || selectedTime == null) {
        throw Exception('Please select both date and time');
      }

      // Format date and time strings consistently
      final dateString = DateFormat('d/M/yyyy').format(selectedDate!);
      final timeString = selectedTime!.format(context);

      // Get provider reference
      final appointmentProvider =
          Provider.of<AppointmentProviderGlobal>(context, listen: false);

      // Use provider to update appointment
      final updated = await appointmentProvider.updateAppointment(
        documentId: widget.documentId,
        patientName: _patientNameController.text.trim(),
        date: dateString,
        time: timeString,
        reason: _reasonController.text.trim(),
        oldPatientName: widget.appointmentEntity.patientName,
        oldDate: widget.appointmentEntity.date,
        userId: widget.appointmentEntity.userId,
      );
      if (!updated) {
        throw Exception('Failed to update appointment');
      }

      // Call the callback to refresh appointment list
      widget.onAppointmentUpdated();

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Appointment updated successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // Navigate back
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('Error updating appointment: $e');

      // Show error message if something goes wrong
      if (mounted) {
        String errorMessage = 'Error updating appointment';
        if (e.toString().contains('permission')) {
          errorMessage = 'Permission denied. Please check your access rights.';
        } else if (e.toString().contains('network')) {
          errorMessage = 'Network error. Please check your connection.';
        } else if (e.toString().contains('not found')) {
          errorMessage = 'Appointment not found. It may have been deleted.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Edit Appointment",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Patient Information",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 16),

              // Patient Name Input
              TextFormField(
                controller: _patientNameController,
                enabled: !_isUpdating,
                decoration: InputDecoration(
                  labelText: 'Patient Name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon:
                      const Icon(Icons.person, color: Color(0xFF1E3A8A)),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter patient name';
                  }
                  if (value.trim().length < 2) {
                    return 'Patient name must be at least 2 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              const Text(
                "Appointment Details",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 16),

              // Appointment reason input field
              TextFormField(
                maxLines: 3,
                controller: _reasonController,
                enabled: !_isUpdating,
                decoration: InputDecoration(
                  labelText: 'Reason for Appointment',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.notes, color: Color(0xFF1E3A8A)),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter reason for appointment';
                  }
                  if (value.trim().length < 5) {
                    return 'Reason must be at least 5 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              const Text(
                "Schedule",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 16),

              // Date selection with validation
              FormField<DateTime>(
                validator: (value) {
                  if (selectedDate == null) {
                    return 'Please select a date';
                  }
                  // Check if selected date is not in the past
                  final today = DateTime.now();
                  final selectedDateOnly = DateTime(selectedDate!.year,
                      selectedDate!.month, selectedDate!.day);
                  final todayOnly =
                      DateTime(today.year, today.month, today.day);

                  if (selectedDateOnly.isBefore(todayOnly)) {
                    return 'Cannot select a past date';
                  }
                  return null;
                },
                builder: (FormFieldState<DateTime> state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: _isUpdating
                            ? null
                            : () {
                                _selectDate(context);
                                state.didChange(selectedDate);
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 16, horizontal: 16),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: state.hasError
                                  ? Colors.red
                                  : Colors.grey.shade400,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            color: _isUpdating ? Colors.grey.shade100 : null,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                color: _isUpdating
                                    ? Colors.grey
                                    : const Color(0xFF1E3A8A),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                selectedDate == null
                                    ? 'Select Date'
                                    : 'Date: ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: _isUpdating ? Colors.grey : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (state.hasError)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 8),
                          child: Text(
                            state.errorText!,
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),

              // Time selection with validation
              FormField<TimeOfDay>(
                validator: (value) {
                  if (selectedTime == null) {
                    return 'Please select a time';
                  }
                  return null;
                },
                builder: (FormFieldState<TimeOfDay> state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: _isUpdating
                            ? null
                            : () {
                                _selectTime(context);
                                state.didChange(selectedTime);
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 16, horizontal: 16),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: state.hasError
                                  ? Colors.red
                                  : Colors.grey.shade400,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            color: _isUpdating ? Colors.grey.shade100 : null,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                color: _isUpdating
                                    ? Colors.grey
                                    : const Color(0xFF1E3A8A),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                selectedTime == null
                                    ? 'Select Time'
                                    : 'Time: ${selectedTime!.format(context)}',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: _isUpdating ? Colors.grey : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (state.hasError)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 8),
                          child: Text(
                            state.errorText!,
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 40),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isUpdating
                          ? null
                          : () {
                              Navigator.of(context).pop();
                            },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF1E3A8A)),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text("Cancel"),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isUpdating ? null : _updateAppointment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E3A8A),
                        foregroundColor: Colors.white,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: _isUpdating
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text("Update"),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
