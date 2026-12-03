import 'package:flutter/material.dart';

const bg = Color(0xFF080C1A),
    card = Color(0xFF111A31),
    edge = Color(0xFF212E4D),
    accent = Color(0xFF6366F1);

const resc = [
  Color(0xFF22C55E),
  Color(0xFFEAB308),
  Color(0xFF334155)
]; // exact, misplaced, wrong
const resemoji = ['🟩', '🟨', '⬛'];
const resicons = [
  Icons.check_rounded,
  Icons.remove_rounded,
  Icons.close_rounded
];
const names = ['Word', 'Color', 'Number'];
const modeicons = [
  Icons.spellcheck_rounded,
  Icons.palette_rounded,
  Icons.pin_rounded
];
const modecolors = [Color(0xFFF59E0B), Color(0xFFEC4899), Color(0xFF3B82F6)];
const palette = [
  Color(0xFFEF4444),
  Color(0xFF3B82F6),
  Color(0xFFA855F7),
  Color(0xFFF97316),
  Color(0xFF06B6D4),
  Color(0xFFEC4899),
];

final themedata = ThemeData(
  brightness: Brightness.dark,
  useMaterial3: true,
  colorSchemeSeed: accent,
  scaffoldBackgroundColor: bg,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: card,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
);
