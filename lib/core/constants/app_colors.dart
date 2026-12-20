import 'package:material_ui/material_ui.dart';

class AppColors {
  static const primary = Color(0xFF0A4EB8);
  static const primaryDark = Color(0xFF06388A);
  static const primaryDeep = Color(0xFF042763);
  static const primaryLight = Color(0xFFEBF3FF);
  static const primarySoft = Color(0xFFF0F5FD);

  static const secondary = Color(0xFF00ACC1); // teal
  static const accentOrange = Color(0xFFF5A623);
  static const accentPurple = Color(0xFF7B42F6);
  static const accentGreen = Color(0xFF1FA958);
  static const accentRed = Color(0xFFE53935);
  static const accentGold = Color(0xFFE7B13E);

  static const background = Color(0xFFF3F6FB);
  static const surface = Color(0xFFFFFFFF);
  static const white = Color(0xFFFFFFFF);

  static const text = Color(0xFF132238);
  static const secondaryText = Color(0xFF64748B);
  static const mutedText = Color(0xFF94A3B8);

  static const border = Color(0xFFE2EBF5);

  static const success = Color(0xFF1FA958);
  static const successSoft = Color(0xFFE8F8EE);
  static const warning = Color(0xFFF5A623);
  static const warningSoft = Color(0xFFFFF6E5);
  static const error = Color(0xFFE03131);

  // Gradients
  static const primaryGradient = LinearGradient(
    colors: [Color(0xFF0D5BD6), Color(0xFF06388A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const headerGradient = LinearGradient(
    colors: [Color(0xFF0E5AD3), Color(0xFF0842A0)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const beachGradient = LinearGradient(
    colors: [Color(0xFF04275E), Color(0xFF0A4EB8), Color(0xFF00ACC1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: const Color(0xFF0A3981).withValues(alpha: 0.07),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
}
