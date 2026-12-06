import 'package:flutter/material.dart';
import '../../../models/customer_response.dart';

class CustomerDropdown extends StatelessWidget {
  final List<CustomerResponse> customers;
  final CustomerResponse? selectedCustomer;
  final bool walkIn;
  final ValueChanged<CustomerResponse?> onChanged;

  const CustomerDropdown({
    super.key,
    required this.customers,
    required this.selectedCustomer,
    required this.walkIn,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (walkIn) {
      return const SizedBox();
    }

    return DropdownButtonFormField<CustomerResponse>(
      value: selectedCustomer,
      decoration: const InputDecoration(
        labelText: "Existing Customer",
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.people),
      ),
      items: customers
          .map(
            (customer) => DropdownMenuItem(
          value: customer,
          child: Text(customer.name),
        ),
      )
          .toList(),
      validator: (_) =>
      selectedCustomer == null ? "Select customer" : null,
      onChanged: onChanged,
    );
  }
}