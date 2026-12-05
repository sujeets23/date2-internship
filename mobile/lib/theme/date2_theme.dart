import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Date2Colors {
  static const Color ink = Color(0xFF000000);
  static const Color action = Color(0xFFE3FF85);
  static const Color canvas = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFF555950);
  static const Color surface = Color(0xFFF3F4EE);
  static const Color border = Color(0xFFD5D9CE);
  static const Color link = Color(0xFF0044DB);
  static const Color danger = Color(0xFFB52442);
  static const Color dangerSoft = Color(0xFFFBE9EE);
  static const Color limeSoft = Color(0xFFF4FFD3);
  static const Color pinkAccent = Color(0xFFF48FB1);
}

class Date2Spacing {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;
  static const double s64 = 64;
}

class Date2Radius {
  static const double r8 = 8;
  static const double r12 = 12;
  static const double r16 = 16;
  static const double r20 = 20;
  static const double r24 = 24;
  static const double r32 = 32;
  static const double pill = 999;
}

class Date2Type {
  static TextStyle display([Color color = Date2Colors.ink]) => GoogleFonts.inter(
        fontSize: 49,
        height: 52 / 49,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.6,
        color: color,
      );

  static TextStyle title([Color color = Date2Colors.ink]) => GoogleFonts.inter(
        fontSize: 32,
        height: 36 / 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        color: color,
      );

  static TextStyle heading([Color color = Date2Colors.ink]) => GoogleFonts.inter(
        fontSize: 23,
        height: 28 / 23,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: color,
      );

  static TextStyle body([Color color = Date2Colors.ink]) => GoogleFonts.inter(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle label([Color color = Date2Colors.ink]) => GoogleFonts.inter(
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle small([Color color = Date2Colors.muted]) => GoogleFonts.inter(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle eyebrow([Color color = Date2Colors.muted]) => GoogleFonts.inter(
        fontSize: 11,
        height: 16 / 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.9,
        color: color,
      );
}

ThemeData buildDate2Theme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: Date2Colors.canvas,
    colorScheme: const ColorScheme.light(
      primary: Date2Colors.action,
      onPrimary: Date2Colors.ink,
      secondary: Date2Colors.surface,
      onSecondary: Date2Colors.ink,
      surface: Date2Colors.canvas,
      onSurface: Date2Colors.ink,
      error: Date2Colors.danger,
      onError: Date2Colors.canvas,
    ),
    dividerColor: Date2Colors.border,
    splashColor: Date2Colors.limeSoft,
  );
}
