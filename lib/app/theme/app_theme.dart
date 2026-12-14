import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/theme/custom_color_scheme.dart';
import 'package:flutter_app/app/theme/custom_text_theme.dart';

/// Class used to publicly expose themes.
///
/// Colors are set role by role instead of `ColorScheme.fromSeed`: the seed
/// algorithm mutes saturation and tints every surface. The palette is indigo
/// (learning actions) and amber (streak, XP and other rewards) on neutral
/// slate, following the Tailwind CSS scales of those names.
class AppTheme {
  AppTheme._();

  /// Corner radius of cards and other large containers.
  static const cardRadius = 24.0;

  /// Corner radius of buttons, inputs and chips.
  static const controlRadius = 16.0;

  static ThemeData getThemeData({required Brightness brightness}) {
    final palette = CustomColorScheme(brightness: brightness);
    final textTheme = CustomTextTheme(colorScheme: palette);
    final colors = brightness == Brightness.light ? _light : _dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colors,
      visualDensity: VisualDensity.standard, // Needed for consistent web and app sizing
      textTheme: textTheme.toMaterialTextTheme(),
      scaffoldBackgroundColor: colors.surface,
      extensions: <ThemeExtension<dynamic>>[
        AppSemanticColors.fromPalette(palette),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge.copyWith(fontWeight: FontWeight.w800),
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
      ),
      filledButtonTheme: FilledButtonThemeData(style: _filledStyle(colors, textTheme)),
      elevatedButtonTheme: ElevatedButtonThemeData(style: _filledStyle(colors, textTheme)),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 56),
          foregroundColor: colors.onSurface,
          backgroundColor: colors.surfaceContainerLowest,
          side: BorderSide(color: colors.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(controlRadius)),
          textStyle: textTheme.titleSmall.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(controlRadius)),
          textStyle: textTheme.labelLarge.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        side: BorderSide(color: colors.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(controlRadius)),
        labelStyle: textTheme.labelLarge.copyWith(color: colors.onSurface, fontWeight: FontWeight.w600),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: colors.primary, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: colors.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelMedium.copyWith(
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? colors.primary : colors.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? colors.onPrimaryContainer : colors.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        indicatorColor: colors.primaryContainer,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.surfaceContainerHigh,
        circularTrackColor: colors.surfaceContainerHigh,
        linearMinHeight: 8,
        borderRadius: BorderRadius.circular(8),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(controlRadius)),
      ),
      dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 1),
      // Warning: IconButtonTheme needs to be set till this is fixed: https://github.com/flutter/flutter/issues/130485
      iconButtonTheme: const IconButtonThemeData(style: ButtonStyle()),
      bottomSheetTheme: _getBottomSheetThemeData(colors: colors),
      scrollbarTheme: ScrollbarThemeData(thumbColor: WidgetStateProperty.all(colors.onSurface.withValues(alpha: 0.3))),
      // Warning: textSelectionTheme must be overwritten here.
      // Overriding theme only around TextField does not work for [selectionHandleColor]
      textSelectionTheme: _getTextSelectionThemeData(colors: colors),
      // This is hotfix that is needed to set correct color for [selectionHandleColor] on iOS.
      cupertinoOverrideTheme: CupertinoThemeData(primaryColor: colors.primary),
    );
  }

  static const _light = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF4F46E5), // indigo-600
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFE0E7FF), // indigo-100
    onPrimaryContainer: Color(0xFF3730A3), // indigo-800
    secondary: Color(0xFF475569), // slate-600
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE2E8F0), // slate-200
    onSecondaryContainer: Color(0xFF1E293B), // slate-800
    tertiary: Color(0xFFF59E0B), // amber-500: rewards
    onTertiary: Color(0xFF451A03),
    tertiaryContainer: Color(0xFFFEF3C7), // amber-100
    onTertiaryContainer: Color(0xFF78350F), // amber-900
    error: Color(0xFFDC2626),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFEE2E2),
    onErrorContainer: Color(0xFF991B1B),
    surface: Color(0xFFF1F5F9), // slate-100: page background
    onSurface: Color(0xFF0F172A), // slate-900
    onSurfaceVariant: Color(0xFF64748B), // slate-500
    surfaceContainerLowest: Color(0xFFFFFFFF), // cards
    surfaceContainerLow: Color(0xFFF8FAFC), // slate-50
    surfaceContainer: Color(0xFFF1F5F9),
    surfaceContainerHigh: Color(0xFFE2E8F0),
    surfaceContainerHighest: Color(0xFFE2E8F0),
    outline: Color(0xFF94A3B8), // slate-400
    outlineVariant: Color(0xFFE2E8F0),
    shadow: Color(0x1F0F172A),
    inverseSurface: Color(0xFF1E293B),
    onInverseSurface: Color(0xFFF1F5F9),
    inversePrimary: Color(0xFFA5B4FC),
  );

  static const _dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF818CF8), // indigo-400
    onPrimary: Color(0xFF1E1B4B),
    primaryContainer: Color(0xFF3730A3),
    onPrimaryContainer: Color(0xFFE0E7FF),
    secondary: Color(0xFFCBD5E1),
    onSecondary: Color(0xFF0F172A),
    secondaryContainer: Color(0xFF334155),
    onSecondaryContainer: Color(0xFFE2E8F0),
    tertiary: Color(0xFFFBBF24), // amber-400
    onTertiary: Color(0xFF451A03),
    tertiaryContainer: Color(0xFF78350F),
    onTertiaryContainer: Color(0xFFFEF3C7),
    error: Color(0xFFF87171),
    onError: Color(0xFF450A0A),
    errorContainer: Color(0xFF7F1D1D),
    onErrorContainer: Color(0xFFFEE2E2),
    surface: Color(0xFF0F172A), // slate-900
    onSurface: Color(0xFFF1F5F9),
    onSurfaceVariant: Color(0xFF94A3B8),
    surfaceContainerLowest: Color(0xFF1E293B), // cards
    surfaceContainerLow: Color(0xFF1E293B),
    surfaceContainer: Color(0xFF0F172A),
    surfaceContainerHigh: Color(0xFF334155),
    surfaceContainerHighest: Color(0xFF334155),
    outline: Color(0xFF64748B),
    outlineVariant: Color(0xFF334155),
    shadow: Color(0x66000000),
    inverseSurface: Color(0xFFF1F5F9),
    onInverseSurface: Color(0xFF0F172A),
    inversePrimary: Color(0xFF4F46E5),
  );

  static ButtonStyle _filledStyle(ColorScheme colors, CustomTextTheme textTheme) => FilledButton.styleFrom(
    minimumSize: const Size(64, 56),
    backgroundColor: colors.primary,
    foregroundColor: colors.onPrimary,
    disabledBackgroundColor: colors.surfaceContainerHigh,
    disabledForegroundColor: colors.onSurfaceVariant,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(controlRadius)),
    textStyle: textTheme.titleMedium.copyWith(fontWeight: FontWeight.w700),
  );
}

BottomSheetThemeData _getBottomSheetThemeData({required ColorScheme colors}) => BottomSheetThemeData(
  backgroundColor: colors.surfaceContainerLowest,
  surfaceTintColor: Colors.transparent,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.only(
      topLeft: Radius.circular(AppTheme.cardRadius),
      topRight: Radius.circular(AppTheme.cardRadius),
    ),
  ),
);

TextSelectionThemeData _getTextSelectionThemeData({required ColorScheme colors}) => TextSelectionThemeData(
  cursorColor: colors.primary,
  selectionColor: colors.primary.withValues(alpha: 0.3),
  selectionHandleColor: colors.primary,
);
