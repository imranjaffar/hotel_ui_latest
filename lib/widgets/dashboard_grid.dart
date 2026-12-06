import 'package:flutter/material.dart';

import 'custom_card.dart';

class DashboardGrid extends StatelessWidget {

  final int totalOrders;
  final double revenue;
  final int dineIn;
  final int takeaway;

  const DashboardGrid({
    super.key,
    required this.totalOrders,
    required this.revenue,
    required this.dineIn,
    required this.takeaway,
  });

  @override
  Widget build(BuildContext context) {

    return GridView.count(

      shrinkWrap: true,

      physics: const NeverScrollableScrollPhysics(),

      crossAxisCount: 2,

      crossAxisSpacing: 10,
      mainAxisSpacing: 10,

      children: [

        CustomCard(
          title: "Orders",
          value: totalOrders.toString(),
          color: Colors.green,
          icon: Icons.shopping_cart,
        ),

        CustomCard(
          title: "Revenue",
          value: "₹ $revenue",
          color: Colors.blue,
          icon: Icons.currency_rupee,
        ),

        CustomCard(
          title: "Dine-In",
          value: dineIn.toString(),
          color: Colors.orange,
          icon: Icons.restaurant,
        ),

        CustomCard(
          title: "Takeaway",
          value: takeaway.toString(),
          color: Colors.purple,
          icon: Icons.delivery_dining,
        ),
      ],
    );
  }
}