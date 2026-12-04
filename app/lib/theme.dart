import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ສີຕາມໂລໂກ້ວົງ HMS
class HmsColors {
  static const primary = Color(0xFF0649A9); // ສີຟ້າ HMS
  static const primaryDark = Color(0xFF03357D);
  static const accent = Color(0xFFC96CE3); // ສີມ່ວງ (ເສັ້ນແປງໃນໂລໂກ້)
  static const fire = Color(0xFFFF8A00); // ສີໄຟ Streak
  static const success = Color(0xFF2EB872);
  static const danger = Color(0xFFE5484D);
  static const ice = Color(0xFF3FA9F5);
  static const bg = Color(0xFFF5F7FC);
  static const muted = Color(0xFF7D8597);

  static const brandGradient = LinearGradient(
    colors: [Color(0xFF0649A9), Color(0xFF5B4FCF), Color(0xFFC96CE3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Font ຫຼັກຂອງແອັບ (ໄຟລ໌ assets/fonts/hms_lao.ttf — ເບິ່ງ pubspec.yaml)
const kAppFont = 'HmsLao';

ThemeData buildTheme() {
  // ສຳຮອງ: ຖ້າ Font ຫຼັກບໍ່ມີຕົວອັກສອນໃດ ຈະໃຊ້ Noto Sans Lao ແທນ
  final fallback = <String>[
    if (GoogleFonts.notoSansLao().fontFamily != null) GoogleFonts.notoSansLao().fontFamily!,
  ];
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: kAppFont,
    fontFamilyFallback: fallback,
    colorScheme: ColorScheme.fromSeed(
      seedColor: HmsColors.primary,
      primary: HmsColors.primary,
      secondary: HmsColors.accent,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: HmsColors.bg,
  );
  final text = base.textTheme.apply(
    fontFamily: kAppFont,
    fontFamilyFallback: fallback,
    bodyColor: const Color(0xFF1C2333),
    displayColor: const Color(0xFF1C2333),
  );
  return base.copyWith(
    textTheme: text.copyWith(
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 16),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 17),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: HmsColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: HmsColors.primaryDark),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shadowColor: HmsColors.primary.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: HmsColors.primary.withValues(alpha: 0.06)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: HmsColors.primary,
        minimumSize: const Size(64, 54),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: HmsColors.primary,
        minimumSize: const Size(64, 54),
        side: const BorderSide(color: HmsColors.primary, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: HmsColors.accent.withValues(alpha: 0.22),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: HmsColors.primary.withValues(alpha: 0.18)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: HmsColors.primary, width: 1.8),
      ),
    ),
  );
}
