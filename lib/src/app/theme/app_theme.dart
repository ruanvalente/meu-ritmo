import 'package:material_ui/material_ui.dart';

import '../../core/design/button_styles.dart';
import '../../core/design/colors.dart';
import '../../core/design/radius.dart';
import '../../core/design/typography.dart';

class AppTheme {
  const AppTheme._();

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.primaryText,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.errorText,
    ),
    textTheme: const TextTheme(
      titleLarge: AppTextStyles.screenTitle,
      titleMedium: AppTextStyles.cardTitle,
      bodyLarge: AppTextStyles.readingBody,
      bodyMedium: AppTextStyles.interfaceBody,
      bodySmall: AppTextStyles.secondary,
      labelLarge: AppTextStyles.button,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.primaryText,
        minimumSize: const Size.fromHeight(AppTypography.buttonMinHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
      ),
    ),
  );

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColorsDark.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColorsDark.primary,
      onPrimary: AppColorsDark.primaryText,
      surface: AppColorsDark.surface,
      onSurface: AppColorsDark.text,
      error: AppColorsDark.errorText,
    ),
    textTheme: const TextTheme(
      titleLarge: AppTextStyles.screenTitle,
      titleMedium: AppTextStyles.cardTitle,
      bodyLarge: AppTextStyles.readingBody,
      bodyMedium: AppTextStyles.interfaceBody,
      bodySmall: AppTextStyles.secondary,
      labelLarge: AppTextStyles.button,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColorsDark.primary,
        foregroundColor: AppColorsDark.primaryText,
        minimumSize: const Size.fromHeight(AppTypography.buttonMinHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        backgroundBuilder: focusRingBackgroundBuilder(radius: AppRadius.button),
      ),
    ),
  );
}
