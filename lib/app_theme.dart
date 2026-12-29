import 'package:flutter/material.dart';

class AppColors {
  static const emerald = Color(0xFF0B3532);
  static const emeraldBright = Color(0xFF0E6B57);
  static const emeraldSoft = Color(0xFFDDEEE7);
  static const ivory = Color(0xFFF3F5EF);
  static const gold = Color(0xFFB08A3E);
  static const goldBright = Color(0xFFE3B94E);
  static const silver = Color(0xFF8FA3AD);
  static const text = Color(0xFF173333);
  static const border = Color(0xFFD2D9D4);
  static const surface = Colors.white;
  static const error = Color(0xFFB3261E);
  static const helper = Color(0xFF647572);
}

class AppSpace {
  static const gap = 16.0;
  static const smallGap = 8.0;
  static const radius = 22.0;
  static const maxWidth = 760.0;
}

class AppIcons {
  static const nisab = Icons.balance_rounded;
  static const assets = Icons.account_balance_wallet_rounded;
  static const review = Icons.fact_check_rounded;
  static const date = Icons.calendar_month_rounded;
  static const source = Icons.link_rounded;
  static const gold = Icons.monetization_on_rounded;
  static const silver = Icons.monetization_on_rounded;
  static const cash = Icons.payments_rounded;
  static const bank = Icons.account_balance_rounded;
  static const other = Icons.diamond_rounded;
  static const liabilities = Icons.trending_down_rounded;
  static const hijri = Icons.nightlight_round;
  static const result = Icons.volunteer_activism_rounded;
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.emeraldBright,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: AppColors.ivory,
  );

  OutlineInputBorder softBorder(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpace.radius),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.emeraldBright,
      onPrimary: Colors.white,
      surface: AppColors.surface,
      error: AppColors.error,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
      fontFamily: 'sans',
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.emerald,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: softBorder(Colors.white),
      enabledBorder: softBorder(Colors.white),
      focusedBorder: softBorder(AppColors.goldBright, 2),
      errorBorder: softBorder(AppColors.error),
      focusedErrorBorder: softBorder(AppColors.error, 2),
      labelStyle: const TextStyle(
        color: AppColors.helper,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: AppColors.silver),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.emeraldBright,
        foregroundColor: Colors.white,
        elevation: 8,
        shadowColor: AppColors.emeraldBright.withValues(alpha: 0.45),
        minimumSize: const Size.fromHeight(58),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.emerald,
        backgroundColor: Colors.white,
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        side: const BorderSide(color: Colors.white),
        minimumSize: const Size.fromHeight(58),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.radius),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.white
            : AppColors.silver,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.emeraldBright
            : AppColors.border,
      ),
    ),
  );
}
