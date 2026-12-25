import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Palet warna Dark Elegan Luxury Gold khusus komponen sapaan & jam Dashboard.
class _GreetingClockColors {
  _GreetingClockColors._();

  static const Color cardInner = Color(0xFF121212);
  static const Color goldPrimary = Color(0xFFD4AF37);
  static const Color goldHighlight = Color(0xFFFFD76A);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA3A3A3);
  static const Color textSupport = Color(0xFFD4D4D8);
}

/// Informasi sapaan dan ikon berdasarkan jam lokal perangkat.
class DashboardGreetingInfo {
  const DashboardGreetingInfo({
    required this.greeting,
    required this.icon,
  });

  final String greeting;
  final IconData icon;

  /// Menentukan sapaan bahasa Indonesia berdasarkan waktu lokal:
  /// - 05.00–10.59: Selamat pagi
  /// - 11.00–14.59: Selamat siang
  /// - 15.00–17.59: Selamat sore
  /// - 18.00–04.59: Selamat malam
  factory DashboardGreetingInfo.fromDateTime(DateTime dateTime) {
    final hour = dateTime.hour;
    if (hour >= 5 && hour < 11) {
      return const DashboardGreetingInfo(
        greeting: 'Selamat pagi',
        icon: Icons.wb_sunny_rounded,
      );
    }
    if (hour >= 11 && hour < 15) {
      return const DashboardGreetingInfo(
        greeting: 'Selamat siang',
        icon: Icons.light_mode_rounded,
      );
    }
    if (hour >= 15 && hour < 18) {
      return const DashboardGreetingInfo(
        greeting: 'Selamat sore',
        icon: Icons.wb_twilight_rounded,
      );
    }
    return const DashboardGreetingInfo(
      greeting: 'Selamat malam',
      icon: Icons.nights_stay_rounded,
    );
  }
}

/// Widget sapaan personal real-time berdasarkan waktu perangkat dan nama
/// pengguna aktif dari session/profil Supabase.
class DashboardPersonalizedGreeting extends StatefulWidget {
  const DashboardPersonalizedGreeting({
    super.key,
    required this.displayName,
    this.nowProvider,
  });

  final String displayName;
  final DateTime Function()? nowProvider;

  @override
  State<DashboardPersonalizedGreeting> createState() =>
      _DashboardPersonalizedGreetingState();
}

class _DashboardPersonalizedGreetingState
    extends State<DashboardPersonalizedGreeting> {
  Timer? _timer;
  late DashboardGreetingInfo _greetingInfo;

  DateTime _currentTime() => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _greetingInfo = DashboardGreetingInfo.fromDateTime(_currentTime());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final nextInfo = DashboardGreetingInfo.fromDateTime(_currentTime());
      // Hanya rebuild saat rentang waktu sapaan benar-benar berganti.
      if (nextInfo.greeting != _greetingInfo.greeting) {
        setState(() {
          _greetingInfo = nextInfo;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trimmedName = widget.displayName.trim();
    final hasValidName =
        trimmedName.isNotEmpty && trimmedName.toLowerCase() != 'pengguna';

    final headingStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
      color: _GreetingClockColors.textPrimary,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
      height: 1.22,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
          decoration: BoxDecoration(
            color: _GreetingClockColors.goldPrimary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _GreetingClockColors.goldPrimary.withValues(alpha: 0.30),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _greetingInfo.icon,
                size: 13.5,
                color: _GreetingClockColors.goldHighlight,
              ),
              const SizedBox(width: 6),
              Text(
                _greetingInfo.greeting,
                style: const TextStyle(
                  color: _GreetingClockColors.goldHighlight,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            style: headingStyle,
            children: [
              TextSpan(
                text: hasValidName
                    ? '${_greetingInfo.greeting}, '
                    : '${_greetingInfo.greeting}!',
              ),
              if (hasValidName)
                TextSpan(
                  text: '$trimmedName!',
                  style: const TextStyle(
                    color: _GreetingClockColors.goldHighlight,
                    fontWeight: FontWeight.w900,
                  ),
                ),
            ],
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        const Text(
          'Semoga aktivitas inventaris hari ini berjalan lancar.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _GreetingClockColors.textSupport,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Komponen jam digital 24 jam (HH:mm:ss), nama hari (EEEE), dan tanggal
/// lengkap (dd MMMM yyyy) berbahasa Indonesia secara real-time untuk Dashboard.
class DashboardLiveClock extends StatefulWidget {
  const DashboardLiveClock({
    super.key,
    required this.compact,
    this.nowProvider,
  });

  final bool compact;
  final DateTime Function()? nowProvider;

  @override
  State<DashboardLiveClock> createState() => _DashboardLiveClockState();
}

class _DashboardLiveClockState extends State<DashboardLiveClock> {
  static const List<String> _idDays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _idMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  Timer? _timer;
  late DateTime _now;

  DateTime _currentTime() => (widget.nowProvider ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _now = _currentTime();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _now = _currentTime();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  String _formatTime24(DateTime dt) {
    try {
      return DateFormat('HH:mm:ss', 'id_ID').format(dt);
    } catch (_) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      final ss = dt.second.toString().padLeft(2, '0');
      return '$hh:$mm:$ss';
    }
  }

  String _formatIndonesianDay(DateTime dt) {
    try {
      return DateFormat('EEEE', 'id_ID').format(dt);
    } catch (_) {
      return _idDays[dt.weekday - 1];
    }
  }

  String _formatIndonesianDate(DateTime dt) {
    try {
      return DateFormat('dd MMMM yyyy', 'id_ID').format(dt);
    } catch (_) {
      final dd = dt.day.toString().padLeft(2, '0');
      final month = _idMonths[dt.month - 1];
      return '$dd $month ${dt.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeText = _formatTime24(_now);
    final dayText = _formatIndonesianDay(_now);
    final dateText = _formatIndonesianDate(_now);

    return Container(
      key: const ValueKey('dashboard_live_clock'),
      padding: EdgeInsets.symmetric(
        horizontal: widget.compact ? 14 : 16,
        vertical: widget.compact ? 11 : 12,
      ),
      decoration: BoxDecoration(
        color: _GreetingClockColors.cardInner.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _GreetingClockColors.goldPrimary.withValues(alpha: 0.34),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: _GreetingClockColors.goldPrimary.withValues(alpha: 0.08),
            blurRadius: 16,
            spreadRadius: -2,
          ),
        ],
      ),
      child: widget.compact
          ? Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _GreetingClockColors.goldPrimary.withValues(
                      alpha: 0.14,
                    ),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: _GreetingClockColors.goldPrimary.withValues(
                        alpha: 0.28,
                      ),
                    ),
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: _GreetingClockColors.goldHighlight,
                  ),
                ),
                const SizedBox(width: 11),
                Text(
                  timeText,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _GreetingClockColors.textPrimary,
                    letterSpacing: 1.0,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        dayText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _GreetingClockColors.goldHighlight,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        dateText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _GreetingClockColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: _GreetingClockColors.goldPrimary.withValues(
                      alpha: 0.14,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _GreetingClockColors.goldPrimary.withValues(
                        alpha: 0.30,
                      ),
                    ),
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    size: 19,
                    color: _GreetingClockColors.goldHighlight,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeText,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _GreetingClockColors.textPrimary,
                        letterSpacing: 1.2,
                        height: 1.08,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dayText,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _GreetingClockColors.goldHighlight,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      dateText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _GreetingClockColors.textSecondary,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
