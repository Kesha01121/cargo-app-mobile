import 'package:material_ui/material_ui.dart';

/// Аппын өнгө. Загвар нь ачааны шошго: цаасан шошго, бэх, улбар шар тууз.
/// Өнгийг зөвхөн эндээс солино.
class CargoColors {
  CargoColors._();

  static const ink = Color(0xFF1B2A33);
  static const tape = Color(0xFFF26B21);
  static const label = Colors.white;
  static const floor = Color(0xFFDDE3E6);
  static const line = Color(0xFF9AA7AE);
}

ThemeData appTheme() {
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
  );
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: CargoColors.tape,
      primary: CargoColors.ink,
      onPrimary: Colors.white,
      surface: CargoColors.label,
    ),
    scaffoldBackgroundColor: CargoColors.floor,
    appBarTheme: const AppBarTheme(
      backgroundColor: CargoColors.ink,
      foregroundColor: Colors.white,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: UnderlineInputBorder(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size.fromHeight(52),
      ),
    ),
  );
}
