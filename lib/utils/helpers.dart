import 'package:flutter/material.dart';

class Helpers {

  static void showSnackBar(
      BuildContext context,
      String message,
      ) {

    ScaffoldMessenger.of(context).showSnackBar(

      SnackBar(
        content: Text(message),
        backgroundColor: Colors.deepOrange,
      ),
    );
  }

  static String formatCurrency(
      double amount,
      ) {

    return "₹ ${amount.toStringAsFixed(2)}";
  }

  static Color getStatusColor(
      String status,
      ) {

    switch (status) {

      case "PAID":
        return Colors.green;

      case "PENDING":
        return Colors.orange;

      default:
        return Colors.grey;
    }
  }
}