import 'package:flutter/material.dart';

class AppointmentTimePicker extends StatelessWidget {
  final TimeOfDay time;
  final VoidCallback onTap;

  const AppointmentTimePicker({
    super.key,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade400),
      ),
      leading: const Icon(Icons.access_time),
      title: const Text("Appointment Time"),
      subtitle: Text(time.format(context)),
      trailing: const Icon(Icons.schedule),
      onTap: onTap,
    );
  }
}