import 'package:flutter/material.dart';

import '../../models/inventory_category.dart';

class InventoryCategoryDropdown extends StatelessWidget {

  final InventoryCategory? value;

  final ValueChanged<InventoryCategory?> onChanged;

  const InventoryCategoryDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<InventoryCategory>(
      value: value,
      decoration: const InputDecoration(
        labelText: "Category",
        border: OutlineInputBorder(),
      ),
      items: InventoryCategory.values.map((e) {
        return DropdownMenuItem(
          value: e,
          child: Text(e.name),
        );
      }).toList(),
      validator: (value) {
        if (value == null) {
          return "Select category";
        }
        return null;
      },
      onChanged: onChanged,
    );
  }
}