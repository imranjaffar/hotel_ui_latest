import 'package:flutter/material.dart';

class InventorySummaryCard extends StatelessWidget {

  final int totalItems;

  final int lowStockItems;

  final int activeItems;

  const InventorySummaryCard({
    super.key,
    required this.totalItems,
    required this.lowStockItems,
    required this.activeItems,
  });

  Widget tile(
      String title,
      String value,
      Color color,
      ) {
    return Expanded(
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(title),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        tile(
          "Items",
          "$totalItems",
          Colors.blue,
        ),
        tile(
          "Active",
          "$activeItems",
          Colors.green,
        ),
        tile(
          "Low Stock",
          "$lowStockItems",
          Colors.red,
        ),
      ],
    );
  }
}