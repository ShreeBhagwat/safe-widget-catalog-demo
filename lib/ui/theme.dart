import 'package:material_ui/material_ui.dart';

/// Colours match the talk deck (Flutter-style dark).
abstract final class C {
  static const bg = Color(0xFF0B1426);
  static const bg2 = Color(0xFF0F1D36);
  static const bg3 = Color(0xFF15284A);
  static const line = Color(0xFF22385C);
  static const ink = Color(0xFFF2F6FB);
  static const body = Color(0xFFA9B8CE);
  static const muted = Color(0xFF7D8FAA);
  static const sky = Color(0xFF3DC2FF);
  static const blue = Color(0xFF0468D7);
  static const amber = Color(0xFFFFB547);
  static const red = Color(0xFFFF6B6B);
  static const green = Color(0xFF4ADE80);
  static const code = Color(0xFF081120);
  static const codeInk = Color(0xFFD6E2F2);
}

/// Explicit fallback for ★ ✓ → so they render everywhere (including the
/// screenshot script, which has no system font fallback).
const symbolFallback = [
  'Apple Symbols',
  'Noto Sans Symbols 2',
  'Segoe UI Symbol',
];

const mono = TextStyle(
  fontFamily: 'JetBrains Mono',
  fontFamilyFallback: [
    'SF Mono',
    'Menlo',
    'Consolas',
    'Roboto Mono',
    'monospace',
    ...symbolFallback,
  ],
);

ThemeData deckTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: C.sky,
      secondary: C.amber,
      surface: C.bg2,
      onSurface: C.ink,
      error: C.red,
    ),
    scaffoldBackgroundColor: C.bg,
    dividerColor: C.line,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: C.ink,
      displayColor: C.ink,
      fontFamilyFallback: symbolFallback,
    ),
  );
}

/// Light theme used *inside* the phone, so the "app" looks like a normal
/// shopping app rather than the presenter UI.
ThemeData phoneTheme() {
  final base = ThemeData(
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(seedColor: C.blue),
    scaffoldBackgroundColor: const Color(0xFFF4F6FA),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamilyFallback: symbolFallback),
  );
}
