import 'package:flutter/material.dart';

class AppTheme {
  static const primary = Color(0xFF7ED92B);
  static const green = Color(0xFF16C784);
  static const red = Color(0xFFEA3943);
  static const bg = Color(0xFF0E1116);
  static const card = Color(0xFF171B22);

  static final dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    cardColor: card,
    colorScheme: const ColorScheme.dark(primary: primary, surface: card),
    appBarTheme: const AppBarTheme(backgroundColor: bg, elevation: 0),
  );
}
