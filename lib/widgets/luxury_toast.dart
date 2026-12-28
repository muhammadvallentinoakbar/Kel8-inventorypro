import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/theme/inventory_palette.dart';

/// Jenis notifikasi snackbar/toast pada aplikasi InventoryPro.
enum LuxuryToastType {
  success,
  error,
  warning,
  info,
}

class _ToastColors {
  _ToastColors._();

  static AppThemeTokens get _t => AppThemeTokens.current;

  static Color get bgPrimary => _t.bgPrimary;
  static Color get bgSecondary => _t.bgSecondary;
  static Color get cardBg => _t.toastBg;

  static Color get goldPrimary => _t.accentPrimary;
  static Color get goldHighlight => _t.accentHighlight;

  static Color get textPrimary => _t.textPrimary;
  static Color get textSecondary => _t.textSecondary;
  static Color get messageSecondary =>
      _t.isLight ? _t.textSecondary : const Color(0xFFD4D4D4);

  static Color get emeraldAccent => _t.emeraldSafe;
  static Color get emeraldText => _t.emeraldText;

  static Color get roseAccent => _t.roseCritical;
  static Color get roseText => _t.roseText;

  static Color get amberAccent => _t.amberLow;
  static Color get amberText => _t.amberText;
}

class _ToastRequest {
  const _ToastRequest({
    required this.title,
    required this.message,
    required this.type,
    required this.duration,
    this.explicitContext,
  });

  final String title;
  final String message;
  final LuxuryToastType type;
  final Duration duration;
  final BuildContext? explicitContext;

  bool matches(_ToastRequest other) {
    return type == other.type &&
        title == other.title &&
        message == other.message;
  }
}

/// Sistem snackbar/toast global **InventoryPro** bertema **Luxury Dark Gold**.
///
/// Fitur utama:
/// - Antrean berurutan (sequential queue) sehingga beberapa notifikasi tidak
///   menumpuk secara berantakan.
/// - Posisi responsif: pojok kanan bawah pada desktop/tablet dan bagian bawah
///   layar dengan margin aman pada mobile.
/// - Animasi slide-up + fade-in saat muncul, fade-out saat hilang, progress bar
///   durasi, pause saat hover, serta tombol tutup (`X`) yang aksesibel.
class LuxuryToast {
  LuxuryToast._();

  static final Queue<_ToastRequest> _queue = Queue<_ToastRequest>();
  static OverlayEntry? _activeEntry;
  static _ToastRequest? _activeRequest;
  static VoidCallback? _activeDismissTrigger;

  static OverlayState? _resolveOverlay(BuildContext? explicitContext) {
    if (explicitContext != null && explicitContext.mounted) {
      final explicitOverlay = Overlay.maybeOf(
        explicitContext,
        rootOverlay: true,
      );
      if (explicitOverlay != null) return explicitOverlay;
    }

    final navOverlay = Get.key.currentState?.overlay;
    if (navOverlay != null && navOverlay.mounted) {
      return navOverlay;
    }

    final overlayContext = Get.overlayContext;
    if (overlayContext != null && overlayContext.mounted) {
      final found = Overlay.maybeOf(overlayContext, rootOverlay: true);
      if (found != null) return found;
    }

    final rootContext = Get.context;
    if (rootContext != null && rootContext.mounted) {
      return Overlay.maybeOf(rootContext, rootOverlay: true);
    }

    return null;
  }

  /// Menampilkan snackbar/toast bertema Luxury Dark Gold melalui antrean global.
  static void show({
    required String title,
    required String message,
    LuxuryToastType type = LuxuryToastType.info,
    Duration duration = const Duration(seconds: 3),
    BuildContext? context,
    bool allowInTestMode = false,
  }) {
    if (!allowInTestMode && Get.testMode) return;
    if (_resolveOverlay(context) == null) return;

    final request = _ToastRequest(
      title: title,
      message: message,
      type: type,
      duration: duration,
      explicitContext: context,
    );

    // Hindari duplikasi beruntun jika notifikasi identik sedang tampil/antre.
    if (_activeRequest != null && _activeRequest!.matches(request)) {
      return;
    }
    if (_queue.any((queued) => queued.matches(request))) {
      return;
    }

    _queue.addLast(request);
    if (_activeEntry == null) {
      _showNext();
    }
  }

  /// Shortcut helper untuk kompatibilitas pola boolean `isError`.
  static void showStatus({
    required String title,
    required String message,
    bool isError = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    show(
      title: title,
      message: message,
      type: isError ? LuxuryToastType.error : LuxuryToastType.success,
      duration: duration,
    );
  }

  /// Menutup paksa notifikasi aktif dan membersihkan antrean.
  static void dismissAll() {
    _queue.clear();
    _removeActiveEntry();
  }

  static void _showNext() {
    if (_queue.isEmpty) {
      _activeRequest = null;
      _activeDismissTrigger = null;
      return;
    }

    final next = _queue.removeFirst();
    final overlay = _resolveOverlay(next.explicitContext);
    if (overlay == null) {
      _queue.clear();
      _activeRequest = null;
      _activeDismissTrigger = null;
      return;
    }

    _activeRequest = next;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) {
        return _LuxuryToastOverlayPositioner(
          child: _AnimatedLuxuryToastHost(
            request: next,
            onRegisterDismiss: (trigger) {
              _activeDismissTrigger = trigger;
            },
            onDismissed: () {
              if (_activeEntry == entry) {
                _removeActiveEntry();
                _showNext();
              }
            },
          ),
        );
      },
    );

    _activeEntry = entry;
    overlay.insert(entry);
  }

  static void dismissCurrent() {
    _activeDismissTrigger?.call();
  }

  static void _removeActiveEntry() {
    _activeDismissTrigger = null;
    _activeRequest = null;
    final entry = _activeEntry;
    _activeEntry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }
}

class _LuxuryToastOverlayPositioner extends StatelessWidget {
  const _LuxuryToastOverlayPositioner({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final safeBottom = math.max(
      media.padding.bottom,
      media.viewInsets.bottom,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : media.size.width;
        final bool isDesktop = width >= 960;
        final bool isTablet = width >= 600 && width < 960;

        if (isDesktop || isTablet) {
          final rightMargin = isDesktop ? 24.0 : 20.0;
          final bottomMargin = (isDesktop ? 24.0 : 20.0) + safeBottom;
          final maxCardWidth = isDesktop ? 420.0 : 390.0;

          return Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: EdgeInsets.only(
                right: rightMargin,
                bottom: bottomMargin,
                left: rightMargin,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: 300,
                  maxWidth: math.min(maxCardWidth, width - (rightMargin * 2)),
                ),
                child: child,
              ),
            ),
          );
        }

        return Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 18 + safeBottom),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.min(520, math.max(0, width - 32)),
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _AnimatedLuxuryToastHost extends StatefulWidget {
  const _AnimatedLuxuryToastHost({
    required this.request,
    required this.onRegisterDismiss,
    required this.onDismissed,
  });

  final _ToastRequest request;
  final ValueChanged<VoidCallback> onRegisterDismiss;
  final VoidCallback onDismissed;

  @override
  State<_AnimatedLuxuryToastHost> createState() =>
      _AnimatedLuxuryToastHostState();
}

class _AnimatedLuxuryToastHostState extends State<_AnimatedLuxuryToastHost>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _progressController;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  bool _isDismissing = false;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
      reverseDuration: const Duration(milliseconds: 210),
    );
    _opacity = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.24),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: widget.request.duration,
    );
    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _startDismiss();
      }
    });

    widget.onRegisterDismiss(_startDismiss);
    _entranceController.forward();
    _progressController.forward();
  }

  @override
  void dispose() {
    _progressController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _startDismiss() async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    _progressController.stop();
    await _entranceController.reverse();
    if (mounted) {
      widget.onDismissed();
    }
  }

  void _onHoverChanged(bool hovered) {
    if (_isDismissing || !mounted) return;
    setState(() => _isHovered = hovered);
    if (hovered) {
      _progressController.stop();
    } else if (!_progressController.isCompleted) {
      _progressController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: MouseRegion(
        onEnter: (_) => _onHoverChanged(true),
        onExit: (_) => _onHoverChanged(false),
        child: Dismissible(
          key: ValueKey(
            '${widget.request.type.name}_${widget.request.title}_${widget.request.message}',
          ),
          direction: DismissDirection.horizontal,
          onDismissed: (_) {
            _isDismissing = true;
            _progressController.stop();
            widget.onDismissed();
          },
          child: FadeTransition(
            opacity: _opacity,
            child: SlideTransition(
              position: _slide,
              child: AnimatedBuilder(
                animation: _progressController,
                builder: (context, _) {
                  final remaining = (1.0 - _progressController.value).clamp(
                    0.0,
                    1.0,
                  );
                  return LuxuryToastCard(
                    type: widget.request.type,
                    title: widget.request.title,
                    message: widget.request.message,
                    progress: remaining,
                    isPaused: _isHovered,
                    onClose: _startDismiss,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu visual snackbar/toast bertema **Luxury Dark Gold** yang dapat
/// digunakan langsung di overlay antrean global maupun pada pengujian UI.
class LuxuryToastCard extends StatefulWidget {
  const LuxuryToastCard({
    super.key,
    required this.type,
    required this.title,
    required this.message,
    this.progress = 1.0,
    this.isPaused = false,
    this.onClose,
  });

  final LuxuryToastType type;
  final String title;
  final String message;
  final double progress;
  final bool isPaused;
  final VoidCallback? onClose;

  @override
  State<LuxuryToastCard> createState() => _LuxuryToastCardState();
}

class _LuxuryToastCardState extends State<LuxuryToastCard> {
  bool _closeHovered = false;

  _ToastVisualStyle _resolveStyle() {
    return switch (widget.type) {
      LuxuryToastType.success => _ToastVisualStyle(
        icon: Icons.check_circle_outline_rounded,
        accentColor: _ToastColors.emeraldAccent,
        accentTextColor: _ToastColors.emeraldText,
        semanticsLabel: 'Notifikasi Berhasil',
      ),
      LuxuryToastType.error => _ToastVisualStyle(
        icon: Icons.error_outline_rounded,
        accentColor: _ToastColors.roseAccent,
        accentTextColor: _ToastColors.roseText,
        semanticsLabel: 'Notifikasi Kesalahan',
      ),
      LuxuryToastType.warning => _ToastVisualStyle(
        icon: Icons.warning_amber_rounded,
        accentColor: _ToastColors.amberAccent,
        accentTextColor: _ToastColors.amberText,
        semanticsLabel: 'Notifikasi Peringatan',
      ),
      LuxuryToastType.info => _ToastVisualStyle(
        icon: Icons.info_outline_rounded,
        accentColor: _ToastColors.goldPrimary,
        accentTextColor: _ToastColors.goldHighlight,
        semanticsLabel: 'Notifikasi Informasi',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeTokens>(
      valueListenable: AppThemeTokens.notifier,
      builder: (context, tokens, _) => _buildCard(context, tokens),
    );
  }

  Widget _buildCard(BuildContext context, AppThemeTokens tokens) {
    final style = _resolveStyle();
    final borderColor = Color.lerp(
      _ToastColors.goldPrimary,
      style.accentColor,
      0.32,
    )!.withValues(alpha: 0.45);

    return Semantics(
      liveRegion: true,
      container: true,
      label: '${style.semanticsLabel}: ${widget.title}. ${widget.message}',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: tokens.shadowColor,
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: style.accentColor.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    _ToastColors.cardBg.withValues(alpha: 0.96),
                    _ToastColors.bgSecondary.withValues(alpha: 0.96),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 13, 10, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: style.accentColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: style.accentColor.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Icon(
                            style.icon,
                            size: 19,
                            color: style.accentTextColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: _ToastColors.textPrimary,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.1,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.message.trim().isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  widget.message,
                                  maxLines: 4,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: widget.type == LuxuryToastType.success
                                        ? _ToastColors.textPrimary
                                        : _ToastColors.messageSecondary,
                                    fontSize: 12.5,
                                    height: 1.38,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) => setState(() => _closeHovered = true),
                          onExit: (_) => setState(() => _closeHovered = false),
                          child: Semantics(
                            button: true,
                            label: 'Tutup notifikasi',
                            child: Tooltip(
                              message: 'Tutup',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: widget.onClose,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: _closeHovered
                                        ? _ToastColors.goldPrimary.withValues(
                                            alpha: 0.16,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _closeHovered
                                          ? _ToastColors.goldPrimary.withValues(
                                              alpha: 0.4,
                                            )
                                          : Colors.transparent,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: _closeHovered
                                        ? _ToastColors.goldHighlight
                                        : _ToastColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    height: 3,
                    width: double.infinity,
                    color: _ToastColors.bgPrimary.withValues(alpha: 0.7),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: widget.progress.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              style.accentColor.withValues(alpha: 0.85),
                              widget.type == LuxuryToastType.info
                                  ? _ToastColors.goldHighlight
                                  : style.accentTextColor,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastVisualStyle {
  const _ToastVisualStyle({
    required this.icon,
    required this.accentColor,
    required this.accentTextColor,
    required this.semanticsLabel,
  });

  final IconData icon;
  final Color accentColor;
  final Color accentTextColor;
  final String semanticsLabel;
}
