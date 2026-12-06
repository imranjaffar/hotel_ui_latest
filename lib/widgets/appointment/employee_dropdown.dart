import 'package:flutter/material.dart';

import '../../../models/employee_response.dart';

class EmployeeDropdown extends StatelessWidget {
  final List<EmployeeResponse> employees;
  final EmployeeResponse? selectedEmployee;
  final ValueChanged<EmployeeResponse?> onChanged;

  const EmployeeDropdown({
    super.key,
    required this.employees,
    required this.selectedEmployee,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<EmployeeResponse>(
      value: selectedEmployee,
      decoration: const InputDecoration(
        labelText: "Employee",
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.person),
      ),
      items: employees
          .map(
            (employee) => DropdownMenuItem(
          value: employee,
          child: Text(employee.username),
        ),
      )
          .toList(),
      validator: (_) =>
      selectedEmployee == null ? "Select employee" : null,
      onChanged: onChanged,
    );
  }
}