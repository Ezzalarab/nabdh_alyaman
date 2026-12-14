import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'color_manageer.dart';
import 'font_manager.dart';
import 'style_manager.dart';
import 'values_manager.dart';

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
        fontSize: FontSize.s16,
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
        textStyle: getRegularStyle(
          color: ColorManager.white,
          fontSize: FontSize.s17,
        ),
        backgroundColor: ColorManager.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSize.s12),
        ),
      ),
    ),
    // text theme
    textTheme: TextTheme(
      displayLarge: getSemiBoldStyle(
        color: ColorManager.darkGrey,
        fontSize: FontSize.s26,
      ),
      displaySmall: getRegularStyle(
        color: ColorManager.black,
        fontSize: FontSize.s22,
      ),
      headlineLarge: getBoldStyle(
        color: ColorManager.primary,
        fontSize: FontSize.s20,
      ),
      titleLarge: getSemiBoldStyle(
        color: ColorManager.white,
        fontSize: FontSize.s16,
      ),
      titleMedium: getRegularStyle(
        color: ColorManager.darkGrey,
        fontSize: FontSize.s16,
      ),
      headlineMedium: getSemiBoldStyle(
        color: ColorManager.darkGrey,
        fontSize: FontSize.s14,
      ),
      labelMedium: getRegularStyle(
        color: ColorManager.link,
        fontSize: FontSize.s14,
      ),
      bodyLarge: getBoldStyle(color: ColorManager.grey, fontSize: FontSize.s16),
      bodyMedium: getRegularStyle(
        color: ColorManager.darkGrey,
        fontSize: FontSize.s16,
      ),
      bodySmall: getRegularStyle(color: ColorManager.grey),
    ),

    // One look for every field (text, dropdown, date): white fill, grey
    // outline, 10px radius, ~56px tall. Screens must not override these.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ColorManager.white,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppPadding.p16,
        vertical: AppPadding.p16,
      ),
      hintStyle: getRegularStyle(
        color: ColorManager.grey,
        fontSize: FontSize.s16,
      ),
      labelStyle: getRegularStyle(
        color: ColorManager.grey,
        fontSize: FontSize.s16,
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

OutlineInputBorder _fieldBorder(Color color, [double width = AppSize.s1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.r10),
      borderSide: BorderSide(color: color, width: width),
    );
