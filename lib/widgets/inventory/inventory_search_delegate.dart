import 'package:flutter/material.dart';

import '../../models/inventory_response.dart';
import '../../widgets/inventory/inventory_card.dart';

class InventorySearchDelegate extends SearchDelegate<InventoryResponse?> {
  final List<InventoryResponse> items;

  InventorySearchDelegate(this.items);

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = "",
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final result = items.where((item) {
      return item.name.toLowerCase().contains(query.toLowerCase()) ||
          (item.brand ?? "")
              .toLowerCase()
              .contains(query.toLowerCase());
    }).toList();

    if (result.isEmpty) {
      return const Center(
        child: Text("No inventory found"),
      );
    }

    return ListView.builder(
      itemCount: result.length,
      itemBuilder: (context, index) {
        final item = result[index];

        return InventoryCard(
          item: item,
          onTap: () => close(context, item),
          onStockIn: () {},
          onStockOut: () {},
          onAdjust: () {},
          onDelete: () {},
        );
      },
    );
  }
}