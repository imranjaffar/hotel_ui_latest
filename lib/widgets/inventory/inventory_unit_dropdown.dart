import 'package:flutter/material.dart';

import '../../models/unit.dart';

class InventoryUnitDropdown extends StatelessWidget {

  final Unit? value;

  final ValueChanged<Unit?> onChanged;

  const InventoryUnitDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<Unit>(
      value: value,
      decoration: const InputDecoration(
        labelText: "Unit",
        border: OutlineInputBorder(),
      ),
      items: Unit.values.map((e) {
        return DropdownMenuItem(
          value: e,
          child: Text(e.name),
        );
      }).toList(),
      validator: (value) {
        if (value == null) {
          return "Select unit";
        }
        return null;
      },
      onChanged: onChanged,
    );
  }
}