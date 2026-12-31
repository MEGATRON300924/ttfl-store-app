import 'package:flutter/material.dart';
abstract final class StoreColors {
  static const ink = Color(0xFF141414);
  static const danfo = Color(0xFFFFC400);
  static const cloud50 = Color(0xFFF5F5F2);
  static const cloud100 = Color(0xFFEDEDE8);
  static const graphite900 = Color(0xFF222220);
  static const graphite700 = Color(0xFF555550);
  static const graphite600 = Color(0xFF70706A);
  static const graphite400 = Color(0xFFA4A49B);
  static const line = Color(0xFFE1E1DA);
  static const white = Color(0xFFFFFFFF);
  static const green = Color(0xFF16834A);
  static const red = Color(0xFFB42318);
}
ThemeData buildStoreTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: StoreColors.danfo, brightness: Brightness.light, primary: StoreColors.ink, secondary: StoreColors.danfo, surface: StoreColors.white, error: StoreColors.red);
  return ThemeData(
    useMaterial3: true, colorScheme: scheme, scaffoldBackgroundColor: StoreColors.cloud50, fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(backgroundColor: StoreColors.white, foregroundColor: StoreColors.ink, elevation: 0, centerTitle: false, surfaceTintColor: Colors.transparent),
    cardTheme: CardThemeData(color: StoreColors.white, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: StoreColors.line))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: StoreColors.white, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: StoreColors.line)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: StoreColors.line)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: StoreColors.ink, width: 1.4))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: StoreColors.ink, foregroundColor: StoreColors.white, minimumSize: const Size(0, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), textStyle: const TextStyle(fontWeight: FontWeight.w700))),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: StoreColors.ink)), dividerColor: StoreColors.line,
  );
}
