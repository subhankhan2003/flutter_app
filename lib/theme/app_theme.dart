import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralized brand, mood, and theme colors for My Emotional Buddy.
class AppColors {
  AppColors._();

  // LIGHT THEME
  static const Color lightBackground = Color(0xFFF7F8FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF7C83FD);
  static const Color lightSecondary = Color(0xFF8DD9C4);
  static const Color lightAccent = Color(0xFFFFC98B);
  static const Color lightText = Color(0xFF25283D);
  static const Color lightTextSecondary = Color(0xFF73778C);
  static const Color lightBorder = Color(0xFFE5E7F0);

  // DARK THEME
  static const Color darkBackground = Color(0xFF11131F);
  static const Color darkSurface = Color(0xFF1B1E2D);
  static const Color darkPrimary = Color(0xFF9297FF);
  static const Color darkSecondary = Color(0xFF76CDB7);
  static const Color darkAccent = Color(0xFFF6B978);
  static const Color darkText = Color(0xFFF5F6FF);
  static const Color darkTextSecondary = Color(0xFFA7AABC);
  static const Color darkBorder = Color(0xFF2B2F42);

  // MOOD COLORS (Shared & soft for both light and dark themes)
  static const Color moodHappy = Color(0xFFFFD166);
  static const Color moodCalm = Color(0xFF8DD9C4);
  static const Color moodNeutral = Color(0xFFAEB4C3);
  static const Color moodSad = Color(0xFF8FA8D8);
  static const Color moodAngry = Color(0xFFE98B8B);
  static const Color moodAnxious = Color(0xFFB59AE8);

  static const Color success = Color(0xFF8DD9C4);
  static const Color error = Color(0xFFE98B8B);
  static const Color warning = Color(0xFFFFC98B);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Backward-compatible aliases used across the project
  static const Color purple = lightPrimary;
  static const Color purpleLight = darkPrimary;
  static const Color pink = Color(0xFFE8A0B8);
  static const Color blue = moodSad;
  static const Color teal = moodCalm;
  static const Color peach = lightAccent;
  static const Color yellow = moodHappy;
  static const Color green = success;
  static const Color red = error;
  static const Color bgDark = darkBackground;
  static const Color bgDark2 = darkSurface;
  static const Color cardBg = darkSurface;
  static const Color textPrimary = lightText;
  static const Color textSecondary = lightTextSecondary;
  static const Color textMuted = lightTextSecondary;
  static const Color border = lightBorder;

  static const Map<String, Color> emotionColors = {
    'happy': moodHappy,
    'excited': moodHappy,
    'confident': moodHappy,
    'calm': moodCalm,
    'peaceful': moodCalm,
    'neutral': moodNeutral,
    'sad': moodSad,
    'lonely': moodSad,
    'angry': moodAngry,
    'anxious': moodAnxious,
    'stressed': moodAnxious,
  };

  static const Map<String, String> emotionEmojis = {
    'happy': '😊',
    'sad': '😢',
    'anxious': '😰',
    'calm': '😌',
    'angry': '😠',
    'excited': '🤩',
    'stressed': '😤',
    'peaceful': '🌸',
    'lonely': '🥺',
    'confident': '💪',
    'neutral': '😐',
  };

  static Color getEmotionColor(String emotion) =>
      emotionColors[emotion.toLowerCase()] ?? moodNeutral;

  static String getEmotionEmoji(String emotion) =>
      emotionEmojis[emotion.toLowerCase()] ?? '😊';

  static List<Color> get moodChartColors => const [
        moodHappy,
        moodCalm,
        moodNeutral,
        moodSad,
        moodAngry,
        moodAnxious,
      ];
}

/// Theme-aware palette accessed via [context.palette] or [Theme.of(context).extension<AppPalette>()].
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final Color background;
  final Color surface;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color onPrimary;
  final Color mutedFill;
  final Color cardShadow;
  final LinearGradient backgroundGradient;
  final LinearGradient headerGradient;
  final LinearGradient primaryGradient;
  final LinearGradient aiGradient;
  final LinearGradient supportiveGradient;

  const AppPalette({
    required this.background,
    required this.surface,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.onPrimary,
    required this.mutedFill,
    required this.cardShadow,
    required this.backgroundGradient,
    required this.headerGradient,
    required this.primaryGradient,
    required this.aiGradient,
    required this.supportiveGradient,
  });

  static const AppPalette light = AppPalette(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    primary: AppColors.lightPrimary,
    secondary: AppColors.lightSecondary,
    accent: AppColors.lightAccent,
    textPrimary: AppColors.lightText,
    textSecondary: AppColors.lightTextSecondary,
    border: AppColors.lightBorder,
    onPrimary: AppColors.onPrimary,
    mutedFill: Color(0xFFF0F2F8),
    cardShadow: Color(0x0D25283D),
    backgroundGradient: LinearGradient(
      colors: [Color(0xFFF7F8FC), Color(0xFFEFF2FB), Color(0xFFF5F8FC)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    headerGradient: LinearGradient(
      colors: [Color(0xFFFFFFFF), Color(0xFFF7F8FC)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF7C83FD), Color(0xFF6B72E6)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    aiGradient: LinearGradient(
      colors: [Color(0xFF7C83FD), Color(0xFF8DD9C4)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    supportiveGradient: LinearGradient(
      colors: [Color(0xFF8DD9C4), Color(0xFF76CDB7)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  static const AppPalette dark = AppPalette(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    primary: AppColors.darkPrimary,
    secondary: AppColors.darkSecondary,
    accent: AppColors.darkAccent,
    textPrimary: AppColors.darkText,
    textSecondary: AppColors.darkTextSecondary,
    border: AppColors.darkBorder,
    onPrimary: AppColors.onPrimary,
    mutedFill: Color(0xFF22263A),
    cardShadow: Color(0x40000000),
    backgroundGradient: LinearGradient(
      colors: [Color(0xFF11131F), Color(0xFF16192B), Color(0xFF11131F)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    headerGradient: LinearGradient(
      colors: [Color(0xFF1B1E2D), Color(0xFF11131F)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF9297FF), Color(0xFF7E84F7)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    aiGradient: LinearGradient(
      colors: [Color(0xFF9297FF), Color(0xFF76CDB7)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    supportiveGradient: LinearGradient(
      colors: [Color(0xFF76CDB7), Color(0xFF5AB8A0)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? primary,
    Color? secondary,
    Color? accent,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? onPrimary,
    Color? mutedFill,
    Color? cardShadow,
    LinearGradient? backgroundGradient,
    LinearGradient? headerGradient,
    LinearGradient? primaryGradient,
    LinearGradient? aiGradient,
    LinearGradient? supportiveGradient,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      accent: accent ?? this.accent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      onPrimary: onPrimary ?? this.onPrimary,
      mutedFill: mutedFill ?? this.mutedFill,
      cardShadow: cardShadow ?? this.cardShadow,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      headerGradient: headerGradient ?? this.headerGradient,
      primaryGradient: primaryGradient ?? this.primaryGradient,
      aiGradient: aiGradient ?? this.aiGradient,
      supportiveGradient: supportiveGradient ?? this.supportiveGradient,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppThemeContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;

  ColorScheme get colors => Theme.of(this).colorScheme;

  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

class AppGradients {
  static LinearGradient backgroundOf(BuildContext context) =>
      context.palette.backgroundGradient;

  static LinearGradient headerOf(BuildContext context) =>
      context.palette.headerGradient;

  static LinearGradient primaryOf(BuildContext context) =>
      context.palette.primaryGradient;

  static LinearGradient aiOf(BuildContext context) =>
      context.palette.aiGradient;

  static LinearGradient supportiveOf(BuildContext context) =>
      context.palette.supportiveGradient;

  // Static fallbacks for legacy call sites
  static final LinearGradient primaryGradient =
      AppPalette.light.primaryGradient;
  static const LinearGradient blueTealGradient = LinearGradient(
    colors: [Color(0xFF8FA8D8), Color(0xFF8DD9C4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static final LinearGradient backgroundGradient =
      AppPalette.light.backgroundGradient;
  static final LinearGradient headerGradient = AppPalette.light.headerGradient;
  static final LinearGradient aiGradient = AppPalette.light.aiGradient;
  static final LinearGradient greenGradient =
      AppPalette.light.supportiveGradient;
}

class AppTheme {
  static ThemeData get light => _build(Brightness.light, AppPalette.light);

  static ThemeData get dark => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness brightness, AppPalette palette) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      secondary: palette.secondary,
      onSecondary: palette.textPrimary,
      tertiary: palette.accent,
      onTertiary: palette.textPrimary,
      error: AppColors.error,
      onError: palette.onPrimary,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.textSecondary,
      outline: palette.border,
      outlineVariant: palette.border,
      surfaceContainerHighest: palette.mutedFill,
    );

    final baseText = isDark
        ? GoogleFonts.interTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.interTextTheme(ThemeData.light().textTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      cardColor: palette.surface,
      dividerColor: palette.border,
      textTheme: baseText.apply(
        bodyColor: palette.textPrimary,
        displayColor: palette.textPrimary,
      ),
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.surface,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: palette.textPrimary),
        titleTextStyle: GoogleFonts.inter(
          color: palette.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        systemOverlayStyle: systemUi(isDark),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border),
        ),
        titleTextStyle: GoogleFonts.inter(
          color: palette.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: GoogleFonts.inter(
          color: palette.textSecondary,
          fontSize: 14,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surface,
        contentTextStyle: GoogleFonts.inter(color: palette.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.mutedFill,
        hintStyle: TextStyle(color: palette.textSecondary),
        labelStyle: TextStyle(color: palette.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.onPrimary;
          return palette.surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.primary;
          return palette.border;
        }),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.mutedFill,
      ),
      dividerTheme: DividerThemeData(color: palette.border, space: 20),
      iconTheme: IconThemeData(color: palette.textPrimary),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: palette.surface,
        selectedItemColor: palette.primary,
        unselectedItemColor: palette.textSecondary,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.primary,
        unselectedLabelColor: palette.textSecondary,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: palette.primary),
      ),
    );
  }

  static SystemUiOverlayStyle systemUi(bool isDark) {
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );
  }
}
