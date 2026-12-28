import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lima pilihan tema global InventoryPro.
enum AppThemeId {
  luxuryDarkGold(
    storageKey: 'luxury_dark_gold',
    name: 'Luxury Dark Gold',
    tagline: 'Default Enterprise',
    description: 'Hitam pekat, charcoal, dan aksen emas elegan',
  ),
  midnightBlue(
    storageKey: 'midnight_blue',
    name: 'Midnight Blue',
    tagline: 'Deep Navy & Electric',
    description: 'Navy gelap modern dengan aksen biru elektrik',
  ),
  emeraldLuxury(
    storageKey: 'emerald_luxury',
    name: 'Emerald Luxury',
    tagline: 'Obsidian & Emerald',
    description: 'Hitam obsidian dan aksen hijau zamrud eksklusif',
  ),
  cleanLight(
    storageKey: 'clean_light',
    name: 'Clean Light',
    tagline: 'Minimalist Daylight',
    description: 'Putih bersih minimalis dengan aksen emas lembut',
  ),
  graphiteOrange(
    storageKey: 'graphite_orange',
    name: 'Graphite Orange',
    tagline: 'Industrial Modern',
    description: 'Abu-abu grafit gelap dengan aksen oranye energik',
  );

  const AppThemeId({
    required this.storageKey,
    required this.name,
    required this.tagline,
    required this.description,
  });

  final String storageKey;
  final String name;
  final String tagline;
  final String description;

  static AppThemeId fromStorageKey(String? raw) {
    for (final value in AppThemeId.values) {
      if (value.storageKey == raw) return value;
    }
    return AppThemeId.luxuryDarkGold;
  }
}

/// Design tokens semantik untuk seluruh komponen InventoryPro.
@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.id,
    required this.brightness,
    required this.bgPrimary,
    required this.sidebarBg,
    required this.bgSecondary,
    required this.cardBg,
    required this.cardInner,
    required this.accentPrimary,
    required this.accentHighlight,
    required this.accentDeep,
    required this.textPrimary,
    required this.textSecondary,
    required this.textOnAccent,
    required this.emeraldSafe,
    required this.emeraldText,
    required this.amberLow,
    required this.amberText,
    required this.roseCritical,
    required this.roseText,
    required this.blueInfo,
    required this.inputBorder,
    required this.borderSubtle,
    required this.shadowColor,
  });

  final AppThemeId id;
  final Brightness brightness;
  final Color bgPrimary;
  final Color sidebarBg;
  final Color bgSecondary;
  final Color cardBg;
  final Color cardInner;
  final Color accentPrimary;
  final Color accentHighlight;
  final Color accentDeep;
  final Color textPrimary;
  final Color textSecondary;
  final Color textOnAccent;
  final Color emeraldSafe;
  final Color emeraldText;
  final Color amberLow;
  final Color amberText;
  final Color roseCritical;
  final Color roseText;
  final Color blueInfo;
  final Color inputBorder;
  final Color borderSubtle;
  final Color shadowColor;

  bool get isLight => brightness == Brightness.light;
  bool get isDark => brightness == Brightness.dark;

  LinearGradient get accentGradient => LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [accentHighlight, accentPrimary, accentDeep],
      );

  LinearGradient get heroAccentGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accentHighlight, accentPrimary, accentDeep],
      );

  LinearGradient get surfaceGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [cardBg, bgSecondary],
      );

  Color get borderStrong => accentPrimary.withValues(alpha: isLight ? 0.48 : 0.42);
  Color get hoverSurface =>
      isLight ? accentPrimary.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.04);
  Color get glassOverlay =>
      isLight ? cardBg.withValues(alpha: 0.96) : cardBg.withValues(alpha: 0.92);
  Color get toastBg => isLight ? cardBg : bgSecondary;

  /// Notifier reaktif global agar overlay/dialog/halaman ikut berubah real-time.
  static final ValueNotifier<AppThemeTokens> notifier =
      ValueNotifier<AppThemeTokens>(AppThemes.luxuryDarkGold);

  /// Token aktif saat ini.
  static AppThemeTokens get current {
    if (Get.isRegistered<ThemeController>()) {
      return Get.find<ThemeController>().tokens;
    }
    return notifier.value;
  }

  /// Mengambil token tema dari [BuildContext] (berlangganan [AnimatedTheme])
  /// dengan fallback aman ke [current].
  static AppThemeTokens of(BuildContext? context) {
    if (context != null) {
      final ext = Theme.of(context).extension<AppThemeTokens>();
      if (ext != null) return ext;
    }
    return current;
  }

  @override
  AppThemeTokens copyWith({
    AppThemeId? id,
    Brightness? brightness,
    Color? bgPrimary,
    Color? sidebarBg,
    Color? bgSecondary,
    Color? cardBg,
    Color? cardInner,
    Color? accentPrimary,
    Color? accentHighlight,
    Color? accentDeep,
    Color? textPrimary,
    Color? textSecondary,
    Color? textOnAccent,
    Color? emeraldSafe,
    Color? emeraldText,
    Color? amberLow,
    Color? amberText,
    Color? roseCritical,
    Color? roseText,
    Color? blueInfo,
    Color? inputBorder,
    Color? borderSubtle,
    Color? shadowColor,
  }) {
    return AppThemeTokens(
      id: id ?? this.id,
      brightness: brightness ?? this.brightness,
      bgPrimary: bgPrimary ?? this.bgPrimary,
      sidebarBg: sidebarBg ?? this.sidebarBg,
      bgSecondary: bgSecondary ?? this.bgSecondary,
      cardBg: cardBg ?? this.cardBg,
      cardInner: cardInner ?? this.cardInner,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      accentHighlight: accentHighlight ?? this.accentHighlight,
      accentDeep: accentDeep ?? this.accentDeep,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textOnAccent: textOnAccent ?? this.textOnAccent,
      emeraldSafe: emeraldSafe ?? this.emeraldSafe,
      emeraldText: emeraldText ?? this.emeraldText,
      amberLow: amberLow ?? this.amberLow,
      amberText: amberText ?? this.amberText,
      roseCritical: roseCritical ?? this.roseCritical,
      roseText: roseText ?? this.roseText,
      blueInfo: blueInfo ?? this.blueInfo,
      inputBorder: inputBorder ?? this.inputBorder,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      shadowColor: shadowColor ?? this.shadowColor,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      id: t < 0.5 ? id : other.id,
      brightness: t < 0.5 ? brightness : other.brightness,
      bgPrimary: Color.lerp(bgPrimary, other.bgPrimary, t) ?? other.bgPrimary,
      sidebarBg: Color.lerp(sidebarBg, other.sidebarBg, t) ?? other.sidebarBg,
      bgSecondary:
          Color.lerp(bgSecondary, other.bgSecondary, t) ?? other.bgSecondary,
      cardBg: Color.lerp(cardBg, other.cardBg, t) ?? other.cardBg,
      cardInner: Color.lerp(cardInner, other.cardInner, t) ?? other.cardInner,
      accentPrimary:
          Color.lerp(accentPrimary, other.accentPrimary, t) ?? other.accentPrimary,
      accentHighlight: Color.lerp(accentHighlight, other.accentHighlight, t) ??
          other.accentHighlight,
      accentDeep: Color.lerp(accentDeep, other.accentDeep, t) ?? other.accentDeep,
      textPrimary:
          Color.lerp(textPrimary, other.textPrimary, t) ?? other.textPrimary,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t) ??
          other.textSecondary,
      textOnAccent:
          Color.lerp(textOnAccent, other.textOnAccent, t) ?? other.textOnAccent,
      emeraldSafe:
          Color.lerp(emeraldSafe, other.emeraldSafe, t) ?? other.emeraldSafe,
      emeraldText:
          Color.lerp(emeraldText, other.emeraldText, t) ?? other.emeraldText,
      amberLow: Color.lerp(amberLow, other.amberLow, t) ?? other.amberLow,
      amberText: Color.lerp(amberText, other.amberText, t) ?? other.amberText,
      roseCritical:
          Color.lerp(roseCritical, other.roseCritical, t) ?? other.roseCritical,
      roseText: Color.lerp(roseText, other.roseText, t) ?? other.roseText,
      blueInfo: Color.lerp(blueInfo, other.blueInfo, t) ?? other.blueInfo,
      inputBorder:
          Color.lerp(inputBorder, other.inputBorder, t) ?? other.inputBorder,
      borderSubtle:
          Color.lerp(borderSubtle, other.borderSubtle, t) ?? other.borderSubtle,
      shadowColor:
          Color.lerp(shadowColor, other.shadowColor, t) ?? other.shadowColor,
    );
  }
}

/// Konfigurasi lengkap 5 tema global InventoryPro.
class AppThemes {
  AppThemes._();

  static const AppThemeTokens luxuryDarkGold = AppThemeTokens(
    id: AppThemeId.luxuryDarkGold,
    brightness: Brightness.dark,
    bgPrimary: Color(0xFF080809),
    sidebarBg: Color(0xFF0A0A0D),
    bgSecondary: Color(0xFF141417),
    cardBg: Color(0xFF19191E),
    cardInner: Color(0xFF111114),
    accentPrimary: Color(0xFFD4AF37),
    accentHighlight: Color(0xFFFFD978),
    accentDeep: Color(0xFF9E7718),
    textPrimary: Color(0xFFF6F2EA),
    textSecondary: Color(0xFFA39B8F),
    textOnAccent: Color(0xFF090909),
    emeraldSafe: Color(0xFF10B981),
    emeraldText: Color(0xFF4ADE80),
    amberLow: Color(0xFFF59E0B),
    amberText: Color(0xFFFBBF24),
    roseCritical: Color(0xFFEF4444),
    roseText: Color(0xFFFCA5A5),
    blueInfo: Color(0xFF3B82F6),
    inputBorder: Color(0x3CD4AF37),
    borderSubtle: Color(0x30D4AF37),
    shadowColor: Color(0x88000000),
  );

  static const AppThemeTokens midnightBlue = AppThemeTokens(
    id: AppThemeId.midnightBlue,
    brightness: Brightness.dark,
    bgPrimary: Color(0xFF060B18),
    sidebarBg: Color(0xFF080F20),
    bgSecondary: Color(0xFF0F172A),
    cardBg: Color(0xFF142038),
    cardInner: Color(0xFF0C1426),
    accentPrimary: Color(0xFF3B82F6),
    accentHighlight: Color(0xFF60A5FA),
    accentDeep: Color(0xFF1D4ED8),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
    textOnAccent: Color(0xFFFFFFFF),
    emeraldSafe: Color(0xFF10B981),
    emeraldText: Color(0xFF34D399),
    amberLow: Color(0xFFF59E0B),
    amberText: Color(0xFFFBBF24),
    roseCritical: Color(0xFFEF4444),
    roseText: Color(0xFFF87171),
    blueInfo: Color(0xFF38BDF8),
    inputBorder: Color(0x453B82F6),
    borderSubtle: Color(0x363B82F6),
    shadowColor: Color(0x88020617),
  );

  static const AppThemeTokens emeraldLuxury = AppThemeTokens(
    id: AppThemeId.emeraldLuxury,
    brightness: Brightness.dark,
    bgPrimary: Color(0xFF060B09),
    sidebarBg: Color(0xFF08100C),
    bgSecondary: Color(0xFF0E1914),
    cardBg: Color(0xFF13221B),
    cardInner: Color(0xFF0B1410),
    accentPrimary: Color(0xFF10B981),
    accentHighlight: Color(0xFF34D399),
    accentDeep: Color(0xFF047857),
    textPrimary: Color(0xFFECFDF5),
    textSecondary: Color(0xFF94ADA0),
    textOnAccent: Color(0xFF03150E),
    emeraldSafe: Color(0xFF22C55E),
    emeraldText: Color(0xFF4ADE80),
    amberLow: Color(0xFFF59E0B),
    amberText: Color(0xFFFBBF24),
    roseCritical: Color(0xFFF43F5E),
    roseText: Color(0xFFFDA4AF),
    blueInfo: Color(0xFF38BDF8),
    inputBorder: Color(0x4410B981),
    borderSubtle: Color(0x3410B981),
    shadowColor: Color(0x88020C08),
  );

  static const AppThemeTokens cleanLight = AppThemeTokens(
    id: AppThemeId.cleanLight,
    brightness: Brightness.light,
    bgPrimary: Color(0xFFF4F5F8),
    sidebarBg: Color(0xFFFFFFFF),
    bgSecondary: Color(0xFFFFFFFF),
    cardBg: Color(0xFFFFFFFF),
    cardInner: Color(0xFFF8FAFC),
    accentPrimary: Color(0xFFC4961A),
    accentHighlight: Color(0xFFE0B84B),
    accentDeep: Color(0xFF9A7210),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textOnAccent: Color(0xFFFFFFFF),
    emeraldSafe: Color(0xFF059669),
    emeraldText: Color(0xFF047857),
    amberLow: Color(0xFFD97706),
    amberText: Color(0xFFB45309),
    roseCritical: Color(0xFFDC2626),
    roseText: Color(0xFFB91C1C),
    blueInfo: Color(0xFF2563EB),
    inputBorder: Color(0xFFCBD5E1),
    borderSubtle: Color(0xFFE2E8F0),
    shadowColor: Color(0x140F172A),
  );

  static const AppThemeTokens graphiteOrange = AppThemeTokens(
    id: AppThemeId.graphiteOrange,
    brightness: Brightness.dark,
    bgPrimary: Color(0xFF101214),
    sidebarBg: Color(0xFF131518),
    bgSecondary: Color(0xFF191C20),
    cardBg: Color(0xFF20242A),
    cardInner: Color(0xFF15181C),
    accentPrimary: Color(0xFFF97316),
    accentHighlight: Color(0xFFFB923C),
    accentDeep: Color(0xFFC2410C),
    textPrimary: Color(0xFFF3F4F6),
    textSecondary: Color(0xFF9CA3AF),
    textOnAccent: Color(0xFF0B0C0E),
    emeraldSafe: Color(0xFF10B981),
    emeraldText: Color(0xFF34D399),
    amberLow: Color(0xFFF59E0B),
    amberText: Color(0xFFFBBF24),
    roseCritical: Color(0xFFEF4444),
    roseText: Color(0xFFFCA5A5),
    blueInfo: Color(0xFF60A5FA),
    inputBorder: Color(0x44F97316),
    borderSubtle: Color(0x34F97316),
    shadowColor: Color(0x88000000),
  );

  static const List<AppThemeTokens> all = [
    luxuryDarkGold,
    midnightBlue,
    emeraldLuxury,
    cleanLight,
    graphiteOrange,
  ];

  static AppThemeTokens byId(AppThemeId id) {
    switch (id) {
      case AppThemeId.luxuryDarkGold:
        return luxuryDarkGold;
      case AppThemeId.midnightBlue:
        return midnightBlue;
      case AppThemeId.emeraldLuxury:
        return emeraldLuxury;
      case AppThemeId.cleanLight:
        return cleanLight;
      case AppThemeId.graphiteOrange:
        return graphiteOrange;
    }
  }

  /// Membangun [ThemeData] Material lengkap yang sinkron dengan [tokens].
  static ThemeData buildThemeData(AppThemeTokens tokens) {
    final isDark = tokens.isDark;
    final base = isDark ? ThemeData.dark() : ThemeData.light();

    final colorScheme = isDark
        ? ColorScheme.dark(
            primary: tokens.accentPrimary,
            secondary: tokens.accentHighlight,
            surface: tokens.cardBg,
            onPrimary: tokens.textOnAccent,
            onSecondary: tokens.textOnAccent,
            onSurface: tokens.textPrimary,
            error: tokens.roseCritical,
          )
        : ColorScheme.light(
            primary: tokens.accentPrimary,
            secondary: tokens.accentHighlight,
            surface: tokens.cardBg,
            onPrimary: tokens.textOnAccent,
            onSecondary: tokens.textOnAccent,
            onSurface: tokens.textPrimary,
            error: tokens.roseCritical,
          );

    return base.copyWith(
      brightness: tokens.brightness,
      scaffoldBackgroundColor: tokens.bgPrimary,
      canvasColor: tokens.cardBg,
      cardColor: tokens.cardBg,
      dividerColor: tokens.borderSubtle,
      colorScheme: colorScheme,
      extensions: <ThemeExtension<dynamic>>[tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.sidebarBg,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      iconTheme: IconThemeData(color: tokens.textPrimary),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: tokens.borderStrong),
        ),
        titleTextStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(
          color: tokens.textSecondary,
          fontSize: 13.5,
          height: 1.5,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: tokens.cardBg,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: tokens.bgSecondary,
        headerForegroundColor: tokens.textPrimary,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.textOnAccent;
          if (states.contains(WidgetState.disabled)) {
            return tokens.textSecondary.withValues(alpha: 0.4);
          }
          return tokens.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accentPrimary;
          return Colors.transparent;
        }),
        todayForegroundColor: WidgetStatePropertyAll(tokens.accentHighlight),
        todayBorder: BorderSide(color: tokens.accentPrimary),
        yearForegroundColor: WidgetStatePropertyAll(tokens.textPrimary),
        rangeSelectionBackgroundColor:
            tokens.accentPrimary.withValues(alpha: 0.18),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: tokens.borderStrong),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(tokens.cardBg),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: tokens.cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: tokens.borderSubtle),
        ),
        textStyle: TextStyle(color: tokens.textPrimary, fontSize: 13),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.cardInner,
        hintStyle: TextStyle(color: tokens.textSecondary),
        labelStyle: TextStyle(color: tokens.textSecondary),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.accentPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.roseCritical),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: tokens.roseCritical, width: 1.5),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: tokens.accentPrimary,
        selectionColor: tokens.accentPrimary.withValues(alpha: 0.25),
        selectionHandleColor: tokens.accentPrimary,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(
          tokens.accentPrimary.withValues(alpha: 0.38),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.accentPrimary,
          foregroundColor: tokens.textOnAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.accentHighlight,
          side: BorderSide(color: tokens.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.accentPrimary,
        ),
      ),
    );
  }
}

/// Controller GetX global untuk Dynamic Theme Customization & persistensi.
class ThemeController extends GetxController {
  static const String storageKey = 'inventory_pro_selected_theme';

  static ThemeController get to => Get.find<ThemeController>();

  final Rx<AppThemeId> currentTheme = AppThemeId.luxuryDarkGold.obs;

  AppThemeTokens get tokens => AppThemes.byId(currentTheme.value);
  ThemeData get themeData => AppThemes.buildThemeData(tokens);

  @override
  void onInit() {
    super.onInit();
    loadSavedTheme();
  }

  /// Memuat tema tersimpan dari SharedPreferences agar bertahan saat restart,
  /// logout, maupun login ulang.
  Future<void> loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(storageKey);
      if (saved != null && saved.isNotEmpty) {
        final resolved = AppThemeId.fromStorageKey(saved);
        _applyThemeInMemory(resolved);
      }
    } catch (_) {
      // Abaikan jika SharedPreferences belum tersedia di lingkungan pengujian tertentu.
    }
  }

  /// Mengganti tema aktif secara real-time tanpa reload dan menyimpannya persisten.
  Future<void> selectTheme(AppThemeId themeId) async {
    _applyThemeInMemory(themeId);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, themeId.storageKey);
    } catch (_) {
      // Tetap pertahankan perubahan tema aktif di memori.
    }
  }

  /// Mengembalikan tema ke default Luxury Dark Gold.
  Future<void> resetToDefault() async {
    await selectTheme(AppThemeId.luxuryDarkGold);
  }

  void _applyThemeInMemory(AppThemeId themeId) {
    currentTheme.value = themeId;
    AppThemeTokens.notifier.value = AppThemes.byId(themeId);
  }
}

/// Wrapper ringan yang memastikan widget anak selalu mengikuti tema aktif
/// baik lewat [AppThemeTokens.notifier] maupun [AnimatedTheme].
class AppThemeBuilder extends StatelessWidget {
  const AppThemeBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AppThemeTokens tokens) builder;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeTokens>(
      valueListenable: AppThemeTokens.notifier,
      builder: (context, tokens, _) {
        final themeData = AppThemes.buildThemeData(tokens);
        return AnimatedTheme(
          data: themeData,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: Builder(
            builder: (themedContext) => builder(themedContext, tokens),
          ),
        );
      },
    );
  }
}
