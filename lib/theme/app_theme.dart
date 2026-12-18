import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppColorTheme {
  teal('default', 'Teal Edukatif'),
  blue('theme-blue', 'Biru'),
  rose('theme-rose', 'Rose'),
  amber('theme-amber', 'Amber'),
  purple('theme-purple', 'Ungu');

  const AppColorTheme(this.key, this.label);
  final String key;
  final String label;

  static AppColorTheme fromKey(String? key) {
    return AppColorTheme.values.firstWhere(
      (t) => t.key == key,
      orElse: () => AppColorTheme.teal,
    );
  }
}

class ThemeController extends ChangeNotifier {
  static const _themeKey = 'app-theme';
  static const _darkKey = 'habit-dark-mode';

  AppColorTheme _colorTheme = AppColorTheme.teal;
  bool _isDark = false;

  AppColorTheme get colorTheme => _colorTheme;
  bool get isDark => _isDark;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _colorTheme = AppColorTheme.fromKey(prefs.getString(_themeKey));
    _isDark = prefs.getBool(_darkKey) ?? false;
    notifyListeners();
  }

  Future<void> setColorTheme(AppColorTheme theme) async {
    if (_colorTheme == theme) return;
    _colorTheme = theme;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, theme.key);
  }

  Future<void> setDarkMode(bool dark) async {
    if (_isDark == dark) return;
    _isDark = dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkKey, dark);
  }
}

@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.bgBase,
    required this.bgSurface,
    required this.bgSurface2,
    required this.bgCardSubtle,
    required this.borderColor,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.primaryDark,
    required this.primarySoft,
  });

  final Color bgBase;
  final Color bgSurface;
  final Color bgSurface2;
  final Color bgCardSubtle;
  final Color borderColor;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color primary;
  final Color primaryDark;
  final Color primarySoft;

  Color get success => const Color(0xFF16A34A);
  Color get warning => const Color(0xFFD97706);
  Color get danger => const Color(0xFFDC2626);

  static AppThemeTokens of(BuildContext context) {
    return Theme.of(context).extension<AppThemeTokens>() ??
        AppTheme.tokensFor(AppColorTheme.teal, Theme.of(context).brightness == Brightness.dark);
  }

  @override
  AppThemeTokens copyWith({
    Color? bgBase,
    Color? bgSurface,
    Color? bgSurface2,
    Color? bgCardSubtle,
    Color? borderColor,
    Color? borderSubtle,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? primary,
    Color? primaryDark,
    Color? primarySoft,
  }) {
    return AppThemeTokens(
      bgBase: bgBase ?? this.bgBase,
      bgSurface: bgSurface ?? this.bgSurface,
      bgSurface2: bgSurface2 ?? this.bgSurface2,
      bgCardSubtle: bgCardSubtle ?? this.bgCardSubtle,
      borderColor: borderColor ?? this.borderColor,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      primarySoft: primarySoft ?? this.primarySoft,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      bgBase: Color.lerp(bgBase, other.bgBase, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgSurface2: Color.lerp(bgSurface2, other.bgSurface2, t)!,
      bgCardSubtle: Color.lerp(bgCardSubtle, other.bgCardSubtle, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
    );
  }
}

class AppTheme {
  static AppThemeTokens tokensFor(AppColorTheme theme, bool isDark) {
    final (primary, primaryDark, primarySoftLight, primarySoftDark) = switch (theme) {
      AppColorTheme.teal => (
          const Color(0xFF006A60),
          const Color(0xFF004D46),
          const Color(0xFFEFFCF9),
          const Color(0xFF00332E),
        ),
      AppColorTheme.blue => (
          const Color(0xFF2563EB),
          const Color(0xFF1D4ED8),
          const Color(0xFFEFF6FF),
          const Color(0xFF172554),
        ),
      AppColorTheme.rose => (
          const Color(0xFFE11D48),
          const Color(0xFFBE123C),
          const Color(0xFFFFF1F2),
          const Color(0xFF4C0519),
        ),
      AppColorTheme.amber => (
          const Color(0xFFD97706),
          const Color(0xFFB45309),
          const Color(0xFFFFFBEB),
          const Color(0xFF451A03),
        ),
      AppColorTheme.purple => (
          const Color(0xFF9333EA),
          const Color(0xFF7E22CE),
          const Color(0xFFFAF5FF),
          const Color(0xFF3B0764),
        ),
    };

    if (isDark) {
      return switch (theme) {
        AppColorTheme.teal => AppThemeTokens(
            bgBase: const Color(0xFF0E1513),
            bgSurface: const Color(0xFF141C1A),
            bgSurface2: const Color(0xFF1B2120),
            bgCardSubtle: const Color(0xFF17201E),
            borderColor: const Color(0xFF273431),
            borderSubtle: const Color(0xFF1C2724),
            textPrimary: const Color(0xFFDEE4E1),
            textSecondary: const Color(0xFFBEC9C6),
            textMuted: const Color(0xFF899390),
            primary: const Color(0xFF51DBCD),
            primaryDark: const Color(0xFF006A60),
            primarySoft: primarySoftDark,
          ),
        AppColorTheme.blue => AppThemeTokens(
            bgBase: const Color(0xFF081426),
            bgSurface: const Color(0xFF0F223D),
            bgSurface2: const Color(0xFF152E52),
            bgCardSubtle: const Color(0xFF10233E),
            borderColor: const Color(0xFF1A3B68),
            borderSubtle: const Color(0xFF132B4D),
            textPrimary: const Color(0xFFDEE4E1),
            textSecondary: const Color(0xFFBEC9C6),
            textMuted: const Color(0xFF899390),
            primary: const Color(0xFF60A5FA),
            primaryDark: primary,
            primarySoft: primarySoftDark,
          ),
        AppColorTheme.rose => AppThemeTokens(
            bgBase: const Color(0xFF1A0812),
            bgSurface: const Color(0xFF29101F),
            bgSurface2: const Color(0xFF38152B),
            bgCardSubtle: const Color(0xFF2B0F21),
            borderColor: const Color(0xFF4C1D3A),
            borderSubtle: const Color(0xFF361329),
            textPrimary: const Color(0xFFDEE4E1),
            textSecondary: const Color(0xFFBEC9C6),
            textMuted: const Color(0xFF899390),
            primary: const Color(0xFFFB7185),
            primaryDark: primary,
            primarySoft: primarySoftDark,
          ),
        AppColorTheme.amber => AppThemeTokens(
            bgBase: const Color(0xFF1A1205),
            bgSurface: const Color(0xFF291E0B),
            bgSurface2: const Color(0xFF38290F),
            bgCardSubtle: const Color(0xFF2B1F0C),
            borderColor: const Color(0xFF4D3714),
            borderSubtle: const Color(0xFF36260E),
            textPrimary: const Color(0xFFDEE4E1),
            textSecondary: const Color(0xFFBEC9C6),
            textMuted: const Color(0xFF899390),
            primary: const Color(0xFFFBBF24),
            primaryDark: primary,
            primarySoft: primarySoftDark,
          ),
        AppColorTheme.purple => AppThemeTokens(
            bgBase: const Color(0xFF150A21),
            bgSurface: const Color(0xFF231236),
            bgSurface2: const Color(0xFF301A4A),
            bgCardSubtle: const Color(0xFF251338),
            borderColor: const Color(0xFF432566),
            borderSubtle: const Color(0xFF2F1847),
            textPrimary: const Color(0xFFDEE4E1),
            textSecondary: const Color(0xFFBEC9C6),
            textMuted: const Color(0xFF899390),
            primary: const Color(0xFFC084FC),
            primaryDark: primary,
            primarySoft: primarySoftDark,
          ),
      };
    }

    return AppThemeTokens(
      bgBase: switch (theme) {
        AppColorTheme.teal => const Color(0xFFF4FAF8),
        AppColorTheme.blue => const Color(0xFFF0F6FF),
        AppColorTheme.rose => const Color(0xFFFFF2F4),
        AppColorTheme.amber => const Color(0xFFFEFCF3),
        AppColorTheme.purple => const Color(0xFFFAF5FF),
      },
      bgSurface: Colors.white,
      bgSurface2: switch (theme) {
        AppColorTheme.teal => const Color(0xFFE7EFEB),
        AppColorTheme.blue => const Color(0xFFEBF3FF),
        AppColorTheme.rose => const Color(0xFFFDEEF2),
        AppColorTheme.amber => const Color(0xFFFBF5E6),
        AppColorTheme.purple => const Color(0xFFF4EBFC),
      },
      bgCardSubtle: switch (theme) {
        AppColorTheme.teal => const Color(0xFFF9FCFA),
        AppColorTheme.blue => const Color(0xFFF0F6FF),
        AppColorTheme.rose => const Color(0xFFFFF1F3),
        AppColorTheme.amber => const Color(0xFFFEF8EB),
        AppColorTheme.purple => const Color(0xFFF8F2FF),
      },
      borderColor: switch (theme) {
        AppColorTheme.teal => const Color(0xFFC9D5D2),
        AppColorTheme.blue => const Color(0xFFDBEAFE),
        AppColorTheme.rose => const Color(0xFFFFE0E6),
        AppColorTheme.amber => const Color(0xFFFEECC7),
        AppColorTheme.purple => const Color(0xFFF0E0FF),
      },
      borderSubtle: switch (theme) {
        AppColorTheme.teal => const Color(0xFFE2EBE8),
        AppColorTheme.blue => const Color(0xFFEDF4FF),
        AppColorTheme.rose => const Color(0xFFFDF0F3),
        AppColorTheme.amber => const Color(0xFFFEF6DF),
        AppColorTheme.purple => const Color(0xFFF7EDFF),
      },
      textPrimary: const Color(0xFF161D1B),
      textSecondary: const Color(0xFF3F4947),
      textMuted: const Color(0xFF6F7977),
      primary: primary,
      primaryDark: primaryDark,
      primarySoft: primarySoftLight,
    );
  }

  static ThemeData buildTheme(AppColorTheme colorTheme, bool isDark) {
    final tokens = tokensFor(colorTheme, isDark);
    final baseText = isDark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: tokens.bgBase,
      colorScheme: ColorScheme.fromSeed(
        seedColor: tokens.primary,
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: tokens.primary,
        surface: tokens.bgSurface,
      ),
      textTheme: GoogleFonts.instrumentSansTextTheme(baseText).apply(
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.bgSurface,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.instrumentSans(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: tokens.textPrimary,
        ),
      ),
      iconTheme: IconThemeData(size: 20, color: tokens.textSecondary),
      cardTheme: CardTheme(
        color: tokens.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: tokens.borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.bgCardSubtle,
        labelStyle: TextStyle(color: tokens.textSecondary),
        hintStyle: TextStyle(color: tokens.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.primary, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.primary,
          foregroundColor: isDark ? const Color(0xFF001E1A) : Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.instrumentSans(fontWeight: FontWeight.w600, fontSize: 14.5),
        ),
      ),
      extensions: [tokens],
    );
  }
}
