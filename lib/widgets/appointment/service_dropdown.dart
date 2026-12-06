import 'package:flutter/material.dart';

import '../../../models/service_response.dart';

class ServiceDropdown extends StatelessWidget {
  final List<ServiceResponse> services;
  final ServiceResponse? selectedService;
  final ValueChanged<ServiceResponse?> onChanged;

  const ServiceDropdown({
    super.key,
    required this.services,
    required this.selectedService,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<ServiceResponse>(
      value: selectedService,
      decoration: const InputDecoration(
        labelText: "Service",
        border: OutlineInputBorder(),
        prefixIcon: Icon(Icons.cut),
      ),
      items: services
          .map(
            (service) => DropdownMenuItem(
          value: service,
          child: Text(
            "${service.name} (₹${service.price})",
          ),
        ),
      )
          .toList(),
      validator: (_) =>
      selectedService == null ? "Select service" : null,
      onChanged: onChanged,
    );
  }
}