import 'package:flutter/material.dart';

import 'app_theme.dart';

export 'app_theme.dart';

/// Palet semantik global InventoryPro yang mengikuti tema aktif.
class InventoryPalette {
  InventoryPalette._();

  static AppThemeTokens get _t => AppThemeTokens.current;

  static Color get slateDark => _t.sidebarBg;
  static Color get slateMid => _t.cardBg;
  static Color get pageBackground => _t.bgPrimary;
  static Color get inputFill => _t.cardInner;
  static Color get inputBorder => _t.inputBorder;
  static Color get cardBorder => _t.borderSubtle;
  static Color get accentAmber => _t.accentPrimary;
  static Color get accentIndigo => _t.blueInfo;
  static Color get accentEmerald => _t.emeraldSafe;
  static Color get accentRose => _t.roseCritical;
  static Color get textMuted => _t.textSecondary;
}
