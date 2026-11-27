import 'package:flutter/material.dart';

import '../domain/health_reading.dart';

/// Tema Material 3 (claro e escuro) com base num verde-azulado "clínico".
abstract final class AppTheme {
  static const seed = Color(0xFF0E7C86);

  static ThemeData light = _build(Brightness.light);
  static ThemeData dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: brightness == Brightness.light ? const Color(0xFFF5F8F9) : scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: brightness == Brightness.light ? Colors.white : scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      chipTheme: ChipThemeData(
        // A cor de seleção basta; o visto chocava com os ícones dos chips.
        showCheckmark: false,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ),
    );
  }

  /// Cores dos medicamentos (escolhidas no formulário).
  static const medicationColors = [
    Color(0xFF0E7C86),
    Color(0xFF6C5CE7),
    Color(0xFFF2994A),
    Color(0xFFE05297),
    Color(0xFF2F80ED),
    Color(0xFF27AE60),
  ];

  static Color medicationColor(int index) => medicationColors[index % medicationColors.length];
}

/// Cores de estado clínico (iguais em claro e escuro, legíveis em ambos).
extension HealthStatusColors on HealthStatus {
  Color get color => switch (this) {
        HealthStatus.low => const Color(0xFF2F80ED),
        HealthStatus.normal => const Color(0xFF27AE60),
        HealthStatus.attention => const Color(0xFFE0A100),
        HealthStatus.high => const Color(0xFFD64545),
      };
}

extension ReadingTypeIcons on ReadingType {
  IconData get icon => switch (this) {
        ReadingType.bloodPressure => Icons.favorite_rounded,
        ReadingType.glucose => Icons.water_drop_rounded,
        ReadingType.heartRate => Icons.monitor_heart_rounded,
        ReadingType.weight => Icons.monitor_weight_rounded,
      };
}
