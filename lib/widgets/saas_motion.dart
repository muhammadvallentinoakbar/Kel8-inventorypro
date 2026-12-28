import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/theme/inventory_palette.dart';

bool get _isWidgetTestEnvironment =>
    Get.testMode ||
    WidgetsBinding.instance.runtimeType.toString().contains('Test');

/// Animasi masuk halus (fade-in + slide-up) saat halaman atau kartu dibuka.
class SaasEntrance extends StatefulWidget {
  const SaasEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.offsetY = 14,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;

  @override
  State<SaasEntrance> createState() => _SaasEntranceState();
}

class _SaasEntranceState extends State<SaasEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _translateY;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _translateY = Tween<double>(
      begin: widget.offsetY,
      end: 0.0,
    ).animate(curved);

    if (_isWidgetTestEnvironment || widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(
          offset: Offset(0, _translateY.value),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Efek melayang lembut untuk elemen ilustrasi SaaS di desktop.
class SaasFloating extends StatefulWidget {
  const SaasFloating({
    super.key,
    required this.child,
    this.amplitude = 6.0,
    this.duration = const Duration(milliseconds: 3400),
  });

  final Widget child;
  final double amplitude;
  final Duration duration;

  @override
  State<SaasFloating> createState() => _SaasFloatingState();
}

class _SaasFloatingState extends State<SaasFloating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _dy;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _dy = Tween<double>(
      begin: -widget.amplitude,
      end: widget.amplitude,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine));

    // Hindari infinite repeat saat mode widget test agar pumpAndSettle tidak timeout.
    if (!_isWidgetTestEnvironment) {
      _controller.repeat(reverse: true);
    } else {
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _dy,
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, _dy.value), child: child),
      child: widget.child,
    );
  }
}

/// Wadah kartu SaaS dengan soft shadow dan animasi hover halus.
class SaasHoverCard extends StatefulWidget {
  const SaasHoverCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.borderRadius = 20,
    this.borderColor = const Color(0xFFE2E8F0),
    this.hoverBorderColor = const Color(0xFF0D9488),
    this.backgroundColor = Colors.white,
    this.gradient,
    this.shadowColor = const Color(0xFF0B1F2E),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color borderColor;
  final Color hoverBorderColor;
  final Color backgroundColor;
  final Gradient? gradient;
  final Color shadowColor;

  @override
  State<SaasHoverCard> createState() => _SaasHoverCardState();
}

class _SaasHoverCardState extends State<SaasHoverCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.gradient == null ? widget.backgroundColor : null,
          gradient: widget.gradient,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: _isHovered
                ? widget.hoverBorderColor.withValues(alpha: 0.58)
                : widget.borderColor,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.shadowColor.withValues(
                alpha: _isHovered ? 0.24 : 0.14,
              ),
              blurRadius: _isHovered ? 24 : 16,
              offset: Offset(0, _isHovered ? 10 : 6),
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

/// Wrapper micro-interaction untuk input form yang memberi halo focus halus.
class SaasFocusField extends StatefulWidget {
  const SaasFocusField({
    super.key,
    required this.child,
    this.borderRadius = 12,
    this.focusColor = const Color(0xFF0D9488),
  });

  final Widget child;
  final double borderRadius;
  final Color focusColor;

  @override
  State<SaasFocusField> createState() => _SaasFocusFieldState();
}

class _SaasFocusFieldState extends State<SaasFocusField> {
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (focused) {
        if (mounted && _hasFocus != focused) {
          setState(() => _hasFocus = focused);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: _hasFocus
              ? [
                  BoxShadow(
                    color: widget.focusColor.withValues(alpha: 0.14),
                    blurRadius: 12,
                    spreadRadius: 1,
                    offset: const Offset(0, 2),
                  ),
                ]
              : const [],
        ),
        child: widget.child,
      ),
    );
  }
}

/// Tombol aksi utama bergaya SaaS dengan efek hover, tekan, dan transisi loading.
class SaasActionButton extends StatefulWidget {
  const SaasActionButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.isLoading = false,
    this.backgroundColor = const Color(0xFF0B1F2E),
    this.foregroundColor = Colors.white,
    this.borderRadius = 12,
    this.verticalPadding = 16,
    this.gradient,
  });

  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final bool isLoading;
  final Color backgroundColor;
  final Color foregroundColor;
  final double borderRadius;
  final double verticalPadding;
  final Gradient? gradient;

  @override
  State<SaasActionButton> createState() => _SaasActionButtonState();
}

class _SaasActionButtonState extends State<SaasActionButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onPressed == null || widget.isLoading;
    final scale = (!isDisabled && _isPressed)
        ? 0.985
        : ((!isDisabled && _isHovered) ? 1.008 : 1.0);

    return MouseRegion(
      cursor: isDisabled
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: Listener(
        onPointerDown: (_) {
          if (!isDisabled) setState(() => _isPressed = true);
        },
        onPointerUp: (_) {
          if (_isPressed) setState(() => _isPressed = false);
        },
        onPointerCancel: (_) {
          if (_isPressed) setState(() => _isPressed = false);
        },
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
              gradient: (!isDisabled && widget.gradient != null)
                  ? widget.gradient
                  : null,
              color: (isDisabled && widget.gradient != null)
                  ? widget.backgroundColor.withValues(alpha: 0.65)
                  : null,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: (!isDisabled && _isHovered)
                  ? [
                      BoxShadow(
                        color: widget.backgroundColor.withValues(alpha: 0.34),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: widget.backgroundColor.withValues(alpha: 0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: FilledButton(
              onPressed: isDisabled ? null : widget.onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: widget.gradient != null
                    ? Colors.transparent
                    : widget.backgroundColor,
                foregroundColor: widget.foregroundColor,
                disabledBackgroundColor: widget.gradient != null
                    ? Colors.transparent
                    : widget.backgroundColor.withValues(alpha: 0.65),
                disabledForegroundColor: widget.foregroundColor.withValues(
                  alpha: 0.9,
                ),
                shadowColor: Colors.transparent,
                padding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: widget.verticalPadding,
                ),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                ),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: widget.isLoading
                    ? Row(
                        key: ValueKey('loading_${widget.label}'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: widget.foregroundColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        key: ValueKey('idle_${widget.label}'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.icon != null) ...[
                            Icon(widget.icon, size: 19),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              widget.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wadah kaca transparan (glassmorphism) ringan untuk badge & callout panel gelap.
class SaasGlassPill extends StatelessWidget {
  const SaasGlassPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    this.borderRadius = 20,
    this.tintOpacity = 0.10,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double tintOpacity;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: tintOpacity),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Indikator kekuatan password visual (tidak mengubah validasi backend/controller).
class PasswordStrengthIndicator extends StatelessWidget {
  const PasswordStrengthIndicator({
    super.key,
    required this.password,
    this.trackColor,
    this.mutedColor,
  });

  final String password;
  final Color? trackColor;
  final Color? mutedColor;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final effectiveTrackColor = trackColor ?? tokens.borderSubtle;
    final effectiveMutedColor = mutedColor ?? tokens.textSecondary;
    final visible = password.isNotEmpty;
    final hasMinLen = password.length >= 6;
    final hasLongLen = password.length >= 10;
    final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
    final hasDigitOrSymbol = RegExp(r'[0-9!@#$%^&*(),.?":{}|<>]').hasMatch(
      password,
    );

    var score = 0;
    if (hasMinLen) score++;
    if (hasLongLen) score++;
    if (hasUpper) score++;
    if (hasDigitOrSymbol) score++;

    final String label;
    final Color color;
    final double factor;

    switch (score) {
      case 0:
      case 1:
        label = hasMinLen ? 'Cukup' : 'Terlalu pendek (min. 6 karakter)';
        color = hasMinLen
            ? tokens.amberLow
            : tokens.roseCritical;
        factor = hasMinLen ? 0.45 : 0.22;
      case 2:
        label = 'Cukup';
        color = tokens.amberLow;
        factor = 0.58;
      case 3:
        label = 'Kuat';
        color = tokens.accentPrimary;
        factor = 0.80;
      default:
        label = 'Sangat Kuat';
        color = tokens.emeraldSafe;
        factor = 1.0;
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: visible
          ? Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        Text(
                          'Kekuatan Password',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: effectiveMutedColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      height: 5,
                      color: effectiveTrackColor,
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        widthFactor: factor,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
