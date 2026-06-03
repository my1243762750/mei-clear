import 'package:flutter/material.dart';

class MeiFontSize {
  static const double xs = 12;
  static const double sm = 14;
  static const double base = 16;
  static const double lg = 18;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 30;
  static const double xxxxl = 36;
  static const double xxxxxl = 48;
  static const double xxxxxxl = 60;
}

class MeiFontWeight {
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
}

class MeiLineHeight {
  static const double tight = 1.25;
  static const double normal = 1.5;
  static const double relaxed = 1.75;
}

class MeiTextStyle {
  static const String? fontFamily = null;

  static const TextStyle xs = TextStyle(fontSize: MeiFontSize.xs, fontWeight: MeiFontWeight.regular, height: MeiLineHeight.normal);
  static const TextStyle sm = TextStyle(fontSize: MeiFontSize.sm, fontWeight: MeiFontWeight.regular, height: MeiLineHeight.normal);
  static const TextStyle base = TextStyle(fontSize: MeiFontSize.base, fontWeight: MeiFontWeight.regular, height: MeiLineHeight.normal);
  static const TextStyle lg = TextStyle(fontSize: MeiFontSize.lg, fontWeight: MeiFontWeight.regular, height: MeiLineHeight.normal);
  static const TextStyle xl = TextStyle(fontSize: MeiFontSize.xl, fontWeight: MeiFontWeight.medium, height: MeiLineHeight.tight);

  static const TextStyle h1 = TextStyle(fontSize: MeiFontSize.xxxxl, fontWeight: MeiFontWeight.bold, height: MeiLineHeight.tight);
  static const TextStyle h2 = TextStyle(fontSize: MeiFontSize.xxxl, fontWeight: MeiFontWeight.semibold, height: MeiLineHeight.tight);
  static const TextStyle h3 = TextStyle(fontSize: MeiFontSize.xxl, fontWeight: MeiFontWeight.semibold, height: MeiLineHeight.tight);
  static const TextStyle h4 = TextStyle(fontSize: MeiFontSize.xl, fontWeight: MeiFontWeight.semibold, height: MeiLineHeight.tight);

  // Monospace style for LongText / CodeBlock
  static TextStyle monoSm = TextStyle(fontSize: MeiFontSize.sm, fontWeight: MeiFontWeight.regular, height: MeiLineHeight.normal, fontFamily: 'monospace');
}
