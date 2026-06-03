import 'package:flutter/material.dart';
import 'mei_colors.dart';

class MeiShadow {
  static List<BoxShadow> sm = [
    BoxShadow(
      color: MeiNeutral.v900.withValues(alpha: 0.06),
      offset: const Offset(0, 1),
      blurRadius: 2,
    ),
  ];

  static List<BoxShadow> md = [
    BoxShadow(
      color: MeiNeutral.v900.withValues(alpha: 0.08),
      offset: const Offset(0, 2),
      blurRadius: 6,
      spreadRadius: -1,
    ),
  ];

  static List<BoxShadow> lg = [
    BoxShadow(
      color: MeiNeutral.v900.withValues(alpha: 0.10),
      offset: const Offset(0, 4),
      blurRadius: 12,
      spreadRadius: -2,
    ),
  ];

  static List<BoxShadow> xl = [
    BoxShadow(
      color: MeiNeutral.v900.withValues(alpha: 0.12),
      offset: const Offset(0, 8),
      blurRadius: 24,
      spreadRadius: -4,
    ),
  ];

  static List<BoxShadow> xxl = [
    BoxShadow(
      color: MeiNeutral.v900.withValues(alpha: 0.14),
      offset: const Offset(0, 16),
      blurRadius: 48,
      spreadRadius: -8,
    ),
  ];
}

class MeiShadowDark {
  static List<BoxShadow> sm = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.30),
      offset: const Offset(0, 1),
      blurRadius: 2,
    ),
  ];

  static List<BoxShadow> md = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.35),
      offset: const Offset(0, 2),
      blurRadius: 6,
      spreadRadius: -1,
    ),
  ];

  static List<BoxShadow> lg = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.40),
      offset: const Offset(0, 4),
      blurRadius: 12,
      spreadRadius: -2,
    ),
  ];

  static List<BoxShadow> xl = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.45),
      offset: const Offset(0, 8),
      blurRadius: 24,
      spreadRadius: -4,
    ),
  ];

  static List<BoxShadow> xxl = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.50),
      offset: const Offset(0, 16),
      blurRadius: 48,
      spreadRadius: -8,
    ),
  ];
}
