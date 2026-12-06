import 'package:flutter/material.dart';

class AppointmentDatePicker extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const AppointmentDatePicker({
    super.key,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade400),
      ),
      leading: const Icon(Icons.calendar_today),
      title: const Text("Appointment Date"),
      subtitle: Text(
        "${date.day.toString().padLeft(2, '0')}/"
            "${date.month.toString().padLeft(2, '0')}/"
            "${date.year}",
      ),
      trailing: const Icon(Icons.edit_calendar),
      onTap: onTap,
    );
  }
}