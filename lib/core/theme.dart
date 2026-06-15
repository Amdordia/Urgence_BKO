import 'package:flutter/material.dart';

class AppTheme {
  // Couleurs institutionnelles
  static const Color darkBackground = Color(0xFF121212); // Fond noir/gris très foncé
  static const Color primaryBlueGreen = Color(0xFF007A7C); // Rappel Ecobank (Bleu/Vert)
  static const Color secondaryRed = Color(0xFFFF3B30); // Rouge vif (urgence médicale)
  static const Color textWhite = Color(0xFFFFFFFF);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      primaryColor: primaryBlueGreen,
      colorScheme: const ColorScheme.dark(
        primary: primaryBlueGreen,
        secondary: secondaryRed,
        surface: darkBackground,
      ),
      fontFamily: 'Roboto', // Typographie sans-serif
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: textWhite, fontWeight: FontWeight.bold),
        displayMedium: TextStyle(color: textWhite, fontWeight: FontWeight.bold),
        bodyLarge: TextStyle(color: textWhite),
        bodyMedium: TextStyle(color: textWhite),
      ).apply(
        bodyColor: textWhite,
        displayColor: textWhite,
        fontFamily: 'Roboto',
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackground,
        elevation: 0,
        iconTheme: IconThemeData(color: textWhite),
        titleTextStyle: TextStyle(
          color: textWhite,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          fontFamily: 'Roboto',
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryBlueGreen,
          foregroundColor: textWhite,
          textStyle: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Roboto'),
        ),
      ),
    );
  }
}
