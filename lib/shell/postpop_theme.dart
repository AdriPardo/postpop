import 'package:material_ui/material_ui.dart';

import 'package:postpop/shell/postpop_colors.dart';

/// Night theme with chunky, rounded type.
ThemeData postPopTheme({String? fontFamily}) {
  final ColorScheme scheme =
      ColorScheme.fromSeed(
        seedColor: PostPopColors.sun,
        brightness: Brightness.dark,
      ).copyWith(
        primary: PostPopColors.sun,
        onPrimary: PostPopColors.ink,
        secondary: PostPopColors.mint,
        surface: PostPopColors.ink,
        onSurface: PostPopColors.cream,
      );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: PostPopColors.ink,
    splashColor: const Color(0x1FFFF8EC),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: PostPopColors.sun,
      selectionColor: Color(0x66FFC93C),
      selectionHandleColor: PostPopColors.sun,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: PostPopColors.sun,
      thumbColor: PostPopColors.sun,
      inactiveTrackColor: PostPopColors.surfaceHigh,
      trackHeight: 8,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => states.contains(WidgetState.selected)
            ? PostPopColors.ink
            : PostPopColors.mist,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (Set<WidgetState> states) => states.contains(WidgetState.selected)
            ? PostPopColors.sun
            : PostPopColors.surfaceHigh,
      ),
    ),
    // Dialogs, toasts, text actions and tabs match the night cards instead of
    // the stock Material look.
    dialogTheme: DialogThemeData(
      backgroundColor: PostPopColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: PostPopColors.stroke, width: 1.5),
      ),
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        color: PostPopColors.cream,
        fontSize: 22,
        fontWeight: FontWeight.w900,
      ),
      contentTextStyle: TextStyle(
        fontFamily: fontFamily,
        color: PostPopColors.mist,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: PostPopColors.surfaceHigh,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: PostPopColors.stroke, width: 1.5),
      ),
      contentTextStyle: TextStyle(
        fontFamily: fontFamily,
        color: PostPopColors.cream,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: PostPopColors.sun,
        minimumSize: const Size(48, 48),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      indicatorColor: PostPopColors.sun,
      indicatorSize: TabBarIndicatorSize.label,
      labelColor: PostPopColors.cream,
      unselectedLabelColor: PostPopColors.mist,
      dividerColor: Colors.transparent,
      overlayColor: WidgetStateProperty.all(const Color(0x14FFF8EC)),
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w900,
      ),
      unselectedLabelStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: PostPopColors.sun,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: PostPopColors.sun,
        foregroundColor: PostPopColors.ink,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
    ),
  );
}
