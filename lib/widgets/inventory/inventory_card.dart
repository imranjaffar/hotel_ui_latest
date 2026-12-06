import 'package:flutter/material.dart';

import '../../models/inventory_response.dart';

class InventoryCard extends StatelessWidget {
  final InventoryResponse item;

  final VoidCallback onTap;
  final VoidCallback onStockIn;
  final VoidCallback onStockOut;
  final VoidCallback onAdjust;
  final VoidCallback onDelete;

  const InventoryCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onStockIn,
    required this.onStockOut,
    required this.onAdjust,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final lowStock = item.lowStock;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: lowStock
                        ? Colors.red.shade100
                        : Colors.green.shade100,
                    child: Icon(
                      Icons.inventory_2,
                      color: lowStock ? Colors.red : Colors.green,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(item.category.name),
                        if ((item.brand ?? "").isNotEmpty) Text(item.brand!),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("${item.availableQuantity} ${item.unit.name}"),
                      if (item.packageStockLabel != null)
                        Text(
                          item.packageStockLabel!,
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if (lowStock) const Chip(label: Text("LOW")),
                    ],
                  ),
                ],
              ),

              const Divider(),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  IconButton(
                    icon: const Icon(Icons.add),
                    tooltip: "Stock In",
                    onPressed: onStockIn,
                  ),
                  IconButton(
                    icon: const Icon(Icons.remove),
                    tooltip: "Stock Out",
                    onPressed: onStockOut,
                  ),
                  IconButton(
                    icon: const Icon(Icons.tune),
                    tooltip: "Adjust",
                    onPressed: onAdjust,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    tooltip: "Delete",
                    onPressed: onDelete,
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
