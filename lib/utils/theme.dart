import 'package:flutter/material.dart';

class AppTheme {

  static ThemeData lightTheme = ThemeData(

    useMaterial3: true,

    primaryColor: Colors.deepOrange,

    scaffoldBackgroundColor:
    const Color(0xfff4f6f9),

    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.deepOrange,
    ),

    appBarTheme: const AppBarTheme(

      backgroundColor: Colors.deepOrange,

      foregroundColor: Colors.white,

      centerTitle: true,

      elevation: 0,
    ),

    elevatedButtonTheme:
    ElevatedButtonThemeData(

      style: ElevatedButton.styleFrom(

        backgroundColor: Colors.deepOrange,

        foregroundColor: Colors.white,

        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 14,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),

    inputDecorationTheme:
    InputDecorationTheme(

      filled: true,

      fillColor: Colors.white,

      contentPadding:
      const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 14,
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),

        borderSide: const BorderSide(
          color: Colors.deepOrange,
          width: 2,
        ),
      ),
    ),

    cardTheme: CardThemeData(

      elevation: 3,

      color: Colors.white,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),

    textTheme: const TextTheme(

      headlineMedium: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),

      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),

      bodyLarge: TextStyle(
        fontSize: 16,
      ),
    ),
  );
}