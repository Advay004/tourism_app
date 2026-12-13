import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF0758C9);
  static const primaryDark = Color(0xFF06449E);
  static const primaryLight = Color(0xFFEAF3FF);

  static const secondary = Color(0xFF00ACC1); // teal
  static const accentOrange = Color(0xFFF2A900);
  static const accentPurple = Color(0xFF8E24AA);
  static const accentGreen = Color(0xFF22A447);

  static const background = Color(0xFFF5F8FC);
  static const surface = Color(0xFFFFFFFF);
  static const white = Color(0xFFFFFFFF);

  static const text = Color(0xFF172033);
  static const secondaryText = Color(0xFF687386);
  static const mutedText = Color(0xFF9AA6B8);

  static const border = Color(0xFFDCE5F0);

  static const success = Color(0xFF22A447);
  static const warning = Color(0xFFF2A900);
  static const error = Color(0xFFD93025);

  // Gradients
  static const primaryGradient = LinearGradient(
    colors: [Color(0xFF0758C9), Color(0xFF00ACC1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const beachGradient = LinearGradient(
    colors: [Color(0xFF04275E), Color(0xFF0758C9), Color(0xFF00ACC1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
