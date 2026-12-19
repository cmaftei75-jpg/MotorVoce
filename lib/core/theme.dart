import 'package:flutter/material.dart';

/// Paleta MotorVoce: alb curat, albastru puternic.
class MV {
  static const blue = Color(0xFF1463FF);
  static const deep = Color(0xFF0A3A8C);
  static const bg = Color(0xFFF3F6FB);
  static const soft = Color(0xFFEEF3FB);
  static const line = Color(0xFFDBE4F0);
  static const ink = Color(0xFF0B1B33);
  static const mute = Color(0xFF5D6C83);
  static const ok = Color(0xFF12A150);
  static const warn = Color(0xFFC27C00);
  static const red = Color(0xFFE0342B);

  static const grad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deep, blue],
  );

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.light).copyWith(
      primary: blue,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
      error: red,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      dividerColor: line,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: ink, letterSpacing: -0.5),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: blue.withAlpha(30),
        height: 66,
        labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ),
    );
  }

  static BoxDecoration card({Color color = Colors.white}) => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: line),
        boxShadow: [BoxShadow(color: deep.withAlpha(14), blurRadius: 20, offset: const Offset(0, 6))],
      );
}
