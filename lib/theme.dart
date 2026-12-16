import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette ricavata dal Lean Canvas.
class C {
  static const burgundy = Color(0xFF7B2333);
  static const cream = Color(0xFFF8F4E9);
  static const gold = Color(0xFFC58B2B);
  static const terracotta = Color(0xFFB8553B);
  static const salmon = Color(0xFFE9A08F);
  static const ink = Color(0xFF2B2B2B);
  static const line = Color(0xFFE3D9C6);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.burgundy,
      primary: C.burgundy,
      secondary: C.gold,
      tertiary: C.terracotta,
      surface: C.cream,
    ),
    scaffoldBackgroundColor: C.cream,
  );
  final t = GoogleFonts.latoTextTheme(base.textTheme).apply(bodyColor: C.ink);
  return base.copyWith(
    textTheme: t.copyWith(
      headlineSmall: GoogleFonts.playfairDisplay(
          fontSize: 26, fontWeight: FontWeight.w700, color: C.burgundy),
      titleLarge: GoogleFonts.playfairDisplay(
          fontSize: 20, fontWeight: FontWeight.w700, color: C.burgundy),
      titleMedium: GoogleFonts.playfairDisplay(
          fontSize: 17, fontWeight: FontWeight.w600, color: C.burgundy),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.cream,
      indicatorColor: C.salmon.withValues(alpha: .5),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          backgroundColor: C.burgundy, foregroundColor: C.cream),
    ),
  );
}

/// Intestazione bordeaux condivisa dalle schermate principali.
class Header extends StatelessWidget {
  const Header({super.key, required this.title, required this.subtitle, this.trailing});
  final String title, subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: C.burgundy,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: GoogleFonts.playfairDisplay(
                          fontSize: 24, fontWeight: FontWeight.w700, color: C.cream)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: C.salmon)),
                ]),
              ),
              if (trailing != null) trailing!,
            ]),
          ),
        ),
      );
}
