import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.pink,
        primary: AppColors.pinkDark,
        secondary: AppColors.navy,
        surface: AppColors.softWhite,
        onSurface: AppColors.darkText,
      ),
      scaffoldBackgroundColor: AppColors.softWhite,
    );

    final body = GoogleFonts.radioCanadaBigTextTheme(base.textTheme);

    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return base.copyWith(
      textTheme: body.copyWith(
        headlineMedium: GoogleFonts.redHatDisplay(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: AppColors.navy,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        hintStyle: const TextStyle(color: AppColors.greyText, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.pink, 2),
        errorBorder: border(Colors.red),
        focusedErrorBorder: border(Colors.red, 2),
      ),
    );
  }
}
