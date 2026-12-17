import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'color_manageer.dart';
import 'font_manager.dart';
import 'style_manager.dart';
import 'values_manager.dart';

/// Corner radius of dropdown popups (one more than the 10px fields).
const kDropdownRadius = BorderRadius.all(Radius.circular(AppRadius.r12));

ThemeData getApplicationTheme() {
  return ThemeData(
    // One app font for every widget, including ones with no explicit style
    // (dropdown items, dialogs, snack bars, text buttons).
    fontFamily: FontConstants.fontFamily,
    // main colors
    primaryColor: ColorManager.primary,
    primaryColorLight: ColorManager.lightPrimary,
    primaryColorDark: ColorManager.darkPrimary,
    disabledColor: ColorManager.grey1,
    splashColor: ColorManager.lightPrimary,

    //
    // Seeded from the brand red so default widgets (TextButton, FilledButton,
    // SegmentedButton, progress indicators, date picker) are not blue.
    colorScheme: ColorScheme.fromSeed(seedColor: ColorManager.primary).copyWith(
      primary: ColorManager.primary,
      onPrimary: ColorManager.white,
      secondary: ColorManager.secondary,
      onSecondary: ColorManager.white,
      surface: ColorManager.white,
      error: ColorManager.error,
    ),

    // FAB: white icon on the brand red, never the Material tonal default.
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: ColorManager.primary,
      foregroundColor: ColorManager.white,
    ),

    // cardview theme
    cardTheme: const CardThemeData(
      color: ColorManager.white,
      shadowColor: ColorManager.grey,
      elevation: AppSize.s4,
    ),

    // app bar theme
    appBarTheme: AppBarTheme(
      foregroundColor: ColorManager.darkGrey,
      elevation: 0,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: ColorManager.white,

        // statusBarBrightness: Brightness.light,
        // systemNavigationBarIconBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
      ),
      // color: ColorManager.white,
      backgroundColor: ColorManager.white,
      centerTitle: true,
      // elevation: AppSize.s4,
      // shadowColor: ColorManager.lightPrimary,
      titleTextStyle: getBoldStyle(
        fontSize: FontSize.s17,
        color: ColorManager.darkGrey,
      ),
    ),

    // button theme
    buttonTheme: const ButtonThemeData(
      shape: StadiumBorder(),
      disabledColor: ColorManager.grey1,
      buttonColor: ColorManager.primary,
      splashColor: ColorManager.lightPrimary,
    ),

    // elevated button theme
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        textStyle: _buttonTextStyle,
        // Explicit: without it the label falls back to the scheme's primary,
        // i.e. red text on a red button.
        foregroundColor: ColorManager.white,
        backgroundColor: ColorManager.primary,
        disabledBackgroundColor: ColorManager.grey2,
        disabledForegroundColor: ColorManager.white,
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r10),
        ),
      ),
    ),

    // Filled / outlined buttons share the elevated button's shape and always
    // keep a readable label colour.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: _buttonTextStyle,
        foregroundColor: ColorManager.white,
        backgroundColor: ColorManager.primary,
        disabledBackgroundColor: ColorManager.grey2,
        disabledForegroundColor: ColorManager.white,
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r10),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: _buttonTextStyle,
        foregroundColor: ColorManager.primary,
        side: const BorderSide(color: ColorManager.primary),
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r10),
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: _buttonTextStyle,
        minimumSize: const Size(64, AppSize.s48),
      ),
    ),

    // Menus (dropdown popups, popup menus): white rounded surface, soft
    // shadow, no Material 3 tint.
    canvasColor: ColorManager.white,
    popupMenuTheme: PopupMenuThemeData(
      color: ColorManager.white,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: kDropdownRadius),
    ),
    // text theme
    textTheme: TextTheme(
      displayLarge: getSemiBoldStyle(
        color: ColorManager.darkGrey,
        fontSize: FontSize.s22,
      ),
      displaySmall: getRegularStyle(
        color: ColorManager.black,
        fontSize: FontSize.s22,
      ),
      headlineLarge: getBoldStyle(
        color: ColorManager.primary,
        fontSize: FontSize.s18,
      ),
      titleLarge: getSemiBoldStyle(
        color: ColorManager.white,
        fontSize: FontSize.s15,
      ),
      titleMedium: getRegularStyle(
        color: ColorManager.darkGrey,
        fontSize: FontSize.s15,
      ),
      headlineMedium: getSemiBoldStyle(
        color: ColorManager.darkGrey,
        fontSize: FontSize.s14,
      ),
      labelMedium: getRegularStyle(
        color: ColorManager.link,
        fontSize: FontSize.s14,
      ),
      bodyLarge: getBoldStyle(color: ColorManager.grey, fontSize: FontSize.s15),
      bodyMedium: getRegularStyle(
        color: ColorManager.darkGrey,
        fontSize: FontSize.s15,
      ),
      bodySmall: getRegularStyle(color: ColorManager.grey),
    ),

    // One look for every field (text, dropdown, date): white fill, grey
    // outline, 10px radius, ~52px tall. Screens must not override these.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ColorManager.white,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppPadding.p16,
        vertical: AppPadding.p14,
      ),
      hintStyle: getRegularStyle(
        color: ColorManager.grey,
        fontSize: FontSize.s15,
      ),
      labelStyle: getRegularStyle(
        color: ColorManager.grey,
        fontSize: FontSize.s15,
      ),
      floatingLabelStyle: getMediumStyle(
        color: ColorManager.grey,
        fontSize: FontSize.s14,
      ),
      errorStyle: getRegularStyle(color: ColorManager.error),
      border: _fieldBorder(ColorManager.lightGrey),
      enabledBorder: _fieldBorder(ColorManager.lightGrey),
      focusedBorder: _fieldBorder(ColorManager.secondary, AppSize.s1_5),
      errorBorder: _fieldBorder(ColorManager.error),
      focusedErrorBorder: _fieldBorder(ColorManager.error, AppSize.s1_5),
      disabledBorder: _fieldBorder(ColorManager.grey2),
    ),
  );
}

/// One label size for every kind of button; the colour comes from the button.
const _buttonTextStyle = TextStyle(
  fontFamily: FontConstants.fontFamily,
  fontSize: FontSize.s15,
);

OutlineInputBorder _fieldBorder(Color color, [double width = AppSize.s1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.r10),
      borderSide: BorderSide(color: color, width: width),
    );
