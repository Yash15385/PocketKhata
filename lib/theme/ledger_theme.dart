import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Authentic physical paper & ink color palette for Pocket Khata.
@immutable
class KhataPalette extends ThemeExtension<KhataPalette> {
  const KhataPalette({
    required this.isDark,
    required this.paper,
    required this.paperAlt,
    required this.ruledLine,
    required this.marginLine,
    required this.ink,
    required this.mutedInk,
    required this.expenseInk,
    required this.incomeInk,
    required this.khataRed,
    required this.khataRedDark,
    required this.brassGold,
    required this.cardShadow,
    required this.stampBg,
    required this.stickyNoteBg,
  });

  final bool isDark;
  final Color paper;
  final Color paperAlt;
  final Color ruledLine;
  final Color marginLine;
  final Color ink;
  final Color mutedInk;
  final Color expenseInk;
  final Color incomeInk;
  final Color khataRed;
  final Color khataRedDark;
  final Color brassGold;
  final Color cardShadow;
  final Color stampBg;
  final Color stickyNoteBg;

  static const KhataPalette dayPaper = KhataPalette(
    isDark: false,
    paper: Color(0xFFFAF6EE),
    paperAlt: Color(0xFFF3ECE0),
    ruledLine: Color(0xFFDCE4EC),
    marginLine: Color(0xFFE57373),
    ink: Color(0xFF222629),
    mutedInk: Color(0xFF6B7278),
    expenseInk: Color(0xFFC62828),
    incomeInk: Color(0xFF2E7D32),
    khataRed: Color(0xFF9E2228),
    khataRedDark: Color(0xFF6B1419),
    brassGold: Color(0xFFC9972C),
    cardShadow: Color(0x1D3B2416),
    stampBg: Color(0xFFECE4D4),
    stickyNoteBg: Color(0xFFFFF8DF),
  );

  static const KhataPalette nightLedger = KhataPalette(
    isDark: true,
    paper: Color(0xFF1E1D1B),
    paperAlt: Color(0xFF282622),
    ruledLine: Color(0xFF34312B),
    marginLine: Color(0xFF9B4949),
    ink: Color(0xFFEDE4D3),
    mutedInk: Color(0xFFA69D8E),
    expenseInk: Color(0xFFEF6C6C),
    incomeInk: Color(0xFF66BB6A),
    khataRed: Color(0xFFB33239),
    khataRedDark: Color(0xFF4B1216),
    brassGold: Color(0xFFD8AD4E),
    cardShadow: Color(0x66000000),
    stampBg: Color(0xFF33302A),
    stickyNoteBg: Color(0xFF2D2A22),
  );

  @override
  KhataPalette copyWith({
    bool? isDark,
    Color? paper,
    Color? paperAlt,
    Color? ruledLine,
    Color? marginLine,
    Color? ink,
    Color? mutedInk,
    Color? expenseInk,
    Color? incomeInk,
    Color? khataRed,
    Color? khataRedDark,
    Color? brassGold,
    Color? cardShadow,
    Color? stampBg,
    Color? stickyNoteBg,
  }) {
    return KhataPalette(
      isDark: isDark ?? this.isDark,
      paper: paper ?? this.paper,
      paperAlt: paperAlt ?? this.paperAlt,
      ruledLine: ruledLine ?? this.ruledLine,
      marginLine: marginLine ?? this.marginLine,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      expenseInk: expenseInk ?? this.expenseInk,
      incomeInk: incomeInk ?? this.incomeInk,
      khataRed: khataRed ?? this.khataRed,
      khataRedDark: khataRedDark ?? this.khataRedDark,
      brassGold: brassGold ?? this.brassGold,
      cardShadow: cardShadow ?? this.cardShadow,
      stampBg: stampBg ?? this.stampBg,
      stickyNoteBg: stickyNoteBg ?? this.stickyNoteBg,
    );
  }

  @override
  KhataPalette lerp(ThemeExtension<KhataPalette>? other, double t) {
    if (other is! KhataPalette) return this;
    return KhataPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      paper: Color.lerp(paper, other.paper, t)!,
      paperAlt: Color.lerp(paperAlt, other.paperAlt, t)!,
      ruledLine: Color.lerp(ruledLine, other.ruledLine, t)!,
      marginLine: Color.lerp(marginLine, other.marginLine, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      expenseInk: Color.lerp(expenseInk, other.expenseInk, t)!,
      incomeInk: Color.lerp(incomeInk, other.incomeInk, t)!,
      khataRed: Color.lerp(khataRed, other.khataRed, t)!,
      khataRedDark: Color.lerp(khataRedDark, other.khataRedDark, t)!,
      brassGold: Color.lerp(brassGold, other.brassGold, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      stampBg: Color.lerp(stampBg, other.stampBg, t)!,
      stickyNoteBg: Color.lerp(stickyNoteBg, other.stickyNoteBg, t)!,
    );
  }
}

/// Convenience typography & theme builders for Pocket Khata.
class LedgerTheme {
  const LedgerTheme._();

  /// Preloads all bundled offline font weights into memory before first paint.
  static Future<void> preloadFonts() {
    return GoogleFonts.pendingFonts([
      GoogleFonts.patrickHand(),
      GoogleFonts.patrickHand(fontWeight: FontWeight.w600),
      GoogleFonts.patrickHand(fontWeight: FontWeight.w700),
      GoogleFonts.courierPrime(),
      GoogleFonts.courierPrime(fontWeight: FontWeight.w700),
      GoogleFonts.lato(),
      GoogleFonts.lato(fontWeight: FontWeight.w500),
      GoogleFonts.lato(fontWeight: FontWeight.w600),
      GoogleFonts.lato(fontWeight: FontWeight.w700),
    ]);
  }

  static KhataPalette paletteOf(BuildContext context) {
    return Theme.of(context).extension<KhataPalette>() ?? KhataPalette.dayPaper;
  }

  static TextStyle handwritten({
    required Color color,
    double fontSize = 22,
    FontWeight fontWeight = FontWeight.w400,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.patrickHand(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle typewriter({
    required Color color,
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w700,
    double? letterSpacing,
  }) {
    return GoogleFonts.courierPrime(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle inkBody({
    required Color color,
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w500,
    double? height,
  }) {
    return GoogleFonts.lato(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
    );
  }

  static ThemeData buildTheme({required bool isNightLedger}) {
    final palette =
        isNightLedger ? KhataPalette.nightLedger : KhataPalette.dayPaper;
    final brightness = isNightLedger ? Brightness.dark : Brightness.light;

    final baseTextTheme = ThemeData(brightness: brightness).textTheme.apply(
      fontFamily: GoogleFonts.lato().fontFamily,
      bodyColor: palette.ink,
      displayColor: palette.ink,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.paper,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: palette.khataRed,
        onPrimary: const Color(0xFFFAF6EE),
        secondary: palette.brassGold,
        onSecondary: const Color(0xFF221A10),
        error: palette.expenseInk,
        onError: Colors.white,
        surface: palette.paperAlt,
        onSurface: palette.ink,
      ),
      textTheme: baseTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.paper,
        foregroundColor: palette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerColor: palette.ruledLine,
      extensions: [palette],
    );
  }
}
