import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/theme/inventory_palette.dart';
import '../../../data/models/sync_models.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../sync/controllers/sync_controller.dart';

/// Halaman **Profil & Pengaturan Sinkronisasi** InventoryPro.
///
/// Menampilkan identitas akun pengguna, status koneksi & sinkronisasi,
/// waktu sinkronisasi terakhir, antrean data `synced = 0`, statistik
/// berhasil/gagal, konflik data, dan tombol **Sinkronisasi Sekarang**.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  AuthController get _authController => Get.find<AuthController>();
  SyncController get _syncController => Get.find<SyncController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncController.refreshPendingStatus();
    });
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text(
          'Apakah Anda yakin ingin keluar dari InventoryPro? '
          'Data lokal yang belum disinkronkan tetap tersimpan di perangkat untuk akun ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: InventoryPalette.slateDark,
            ),
            onPressed: () => Get.back(result: true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _authController.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InventoryPalette.pageBackground,
      appBar: AppBar(
        backgroundColor: InventoryPalette.slateDark,
        foregroundColor: Colors.white,
        title: const Text(
          'Profil & Pengaturan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _syncController.refreshPendingStatus,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Obx(
                      () => _AccountCard(
                        displayName: _authController.displayName,
                        email: _authController.userEmail,
                        userId: _authController.currentUser.value?.id ?? '-',
                        isOnline: _syncController.isOnline.value,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Obx(
                      () => _SyncStatusCard(
                        isOnline: _syncController.isOnline.value,
                        isSyncing: _syncController.isSyncing.value,
                        phase: _syncController.phase.value,
                        lastSyncAt: _syncController.lastSyncAt.value,
                        pendingTotal: _syncController.pendingCount.value,
                        pendingCategories:
                            _syncController.pendingCategoriesCount.value,
                        pendingItems: _syncController.pendingItemsCount.value,
                        pendingTransactions:
                            _syncController.pendingTransactionsCount.value,
                        pendingPhotos: _syncController.pendingPhotosCount.value,
                        lastSuccessCount:
                            _syncController.lastSuccessCount.value,
                        lastFailedCount: _syncController.lastFailedCount.value,
                        lastPulledCount: _syncController.lastPulledCount.value,
                        lastErrorMessage:
                            _syncController.lastErrorMessage.value,
                        onSyncNow: () => _syncController.syncNow(silent: false),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Obx(() {
                      final conflicts = _syncController.conflicts;
                      if (conflicts.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _ConflictsCard(
                          conflicts: conflicts.toList(),
                          onResolve: _syncController.markConflictResolved,
                          onClearResolved:
                              _syncController.clearResolvedConflicts,
                        ),
                      );
                    }),
                    _SettingsLinksCard(
                      onOpenNotifications: () =>
                          Get.toNamed(Routes.notifications),
                      onOpenReports: () => Get.toNamed(Routes.reports),
                      onLogout: _confirmLogout,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.displayName,
    required this.email,
    required this.userId,
    required this.isOnline,
  });

  final String displayName;
  final String email;
  final String userId;
  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'U';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            InventoryPalette.slateDark,
            InventoryPalette.slateMid,
            Color(0xFF1E1B4B),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: InventoryPalette.accentAmber,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: InventoryPalette.slateDark,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _PillBadge(
                      icon: isOnline
                          ? Icons.wifi_rounded
                          : Icons.wifi_off_rounded,
                      label: isOnline ? 'Online' : 'Offline',
                      color: isOnline
                          ? InventoryPalette.accentEmerald
                          : InventoryPalette.accentRose,
                    ),
                    _PillBadge(
                      icon: Icons.verified_user_outlined,
                      label: 'ID: ${_shortenId(userId)}',
                      color: InventoryPalette.accentAmber,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _shortenId(String id) {
    if (id.length <= 10) return id;
    return '${id.substring(0, 8)}...';
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SyncStatusCard extends StatelessWidget {
  const _SyncStatusCard({
    required this.isOnline,
    required this.isSyncing,
    required this.phase,
    required this.lastSyncAt,
    required this.pendingTotal,
    required this.pendingCategories,
    required this.pendingItems,
    required this.pendingTransactions,
    required this.pendingPhotos,
    required this.lastSuccessCount,
    required this.lastFailedCount,
    required this.lastPulledCount,
    required this.lastErrorMessage,
    required this.onSyncNow,
  });

  final bool isOnline;
  final bool isSyncing;
  final SyncStatePhase phase;
  final DateTime? lastSyncAt;
  final int pendingTotal;
  final int pendingCategories;
  final int pendingItems;
  final int pendingTransactions;
  final int pendingPhotos;
  final int lastSuccessCount;
  final int lastFailedCount;
  final int lastPulledCount;
  final String? lastErrorMessage;
  final VoidCallback onSyncNow;

  @override
  Widget build(BuildContext context) {
    final lastSyncText = lastSyncAt == null
        ? 'Belum pernah sinkronisasi'
        : DateFormat('dd MMM yyyy, HH:mm:ss', 'id_ID').format(
            lastSyncAt!.toLocal(),
          );

    final statusColor = switch (phase) {
      SyncStatePhase.success => InventoryPalette.accentEmerald,
      SyncStatePhase.syncing => InventoryPalette.accentIndigo,
      SyncStatePhase.partialError => InventoryPalette.accentAmber,
      SyncStatePhase.error || SyncStatePhase.offline => InventoryPalette.accentRose,
      SyncStatePhase.idle => InventoryPalette.slateMid,
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sinkronisasi SQLite & Supabase',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: InventoryPalette.slateDark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Perubahan disimpan di SQLite terlebih dahulu dan disinkronkan saat online',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: InventoryPalette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  phase.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoMetricRow(
            icon: Icons.schedule_rounded,
            label: 'Sinkronisasi Terakhir',
            value: lastSyncText,
          ),
          const Divider(height: 20),
          _InfoMetricRow(
            icon: Icons.hourglass_top_rounded,
            label: 'Menunggu Sinkronisasi (synced = 0)',
            value: '$pendingTotal data',
            valueColor: pendingTotal > 0
                ? InventoryPalette.accentAmber
                : InventoryPalette.accentEmerald,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MiniCountChip(label: 'Kategori: $pendingCategories'),
              _MiniCountChip(label: 'Barang: $pendingItems'),
              _MiniCountChip(label: 'Transaksi: $pendingTransactions'),
              _MiniCountChip(label: 'Foto Lokal: $pendingPhotos'),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Berhasil Kirim',
                  value: '$lastSuccessCount',
                  color: InventoryPalette.accentEmerald,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Gagal Kirim',
                  value: '$lastFailedCount',
                  color: InventoryPalette.accentRose,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Diperbarui Cloud',
                  value: '$lastPulledCount',
                  color: InventoryPalette.accentIndigo,
                ),
              ),
            ],
          ),
          if (lastErrorMessage != null && lastErrorMessage!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: Colors.red.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lastErrorMessage!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.red.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: isSyncing ? null : onSyncNow,
            style: FilledButton.styleFrom(
              backgroundColor: InventoryPalette.slateDark,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.sync_rounded),
            label: Text(
              isSyncing ? 'Sedang Menyinkronkan...' : 'Sinkronisasi Sekarang',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          if (!isOnline) ...[
            const SizedBox(height: 8),
            const Text(
              'Perangkat sedang offline. Perubahan baru tetap aman di SQLite dan akan dikirim otomatis saat koneksi kembali.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: InventoryPalette.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoMetricRow extends StatelessWidget {
  const _InfoMetricRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: InventoryPalette.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: InventoryPalette.slateMid,
              fontSize: 13.5,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: valueColor ?? InventoryPalette.slateDark,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }
}

class _MiniCountChip extends StatelessWidget {
  const _MiniCountChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: InventoryPalette.inputFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: InventoryPalette.slateMid,
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: InventoryPalette.slateMid,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConflictsCard extends StatelessWidget {
  const _ConflictsCard({
    required this.conflicts,
    required this.onResolve,
    required this.onClearResolved,
  });

  final List<SyncConflictModel> conflicts;
  final Future<void> Function(String conflictId) onResolve;
  final Future<void> Function() onClearResolved;

  @override
  Widget build(BuildContext context) {
    final hasResolved = conflicts.any((c) => c.resolved);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InventoryPalette.cardBorder),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Catatan Konflik Data',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: InventoryPalette.slateDark,
                  ),
                ),
              ),
              if (hasResolved)
                TextButton(
                  onPressed: onClearResolved,
                  child: const Text('Bersihkan Selesai'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: conflicts.length,
            separatorBuilder: (_, _) => const Divider(height: 16),
            itemBuilder: (context, index) {
              final c = conflicts[index];
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    c.resolved
                        ? Icons.check_circle_outline_rounded
                        : Icons.warning_amber_rounded,
                    size: 20,
                    color: c.resolved
                        ? InventoryPalette.accentEmerald
                        : InventoryPalette.accentAmber,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.entityLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: InventoryPalette.slateDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.message,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: InventoryPalette.slateMid,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!c.resolved)
                    TextButton(
                      onPressed: () => onResolve(c.id),
                      child: const Text('Tandai Selesai'),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SettingsLinksCard extends StatelessWidget {
  const _SettingsLinksCard({
    required this.onOpenNotifications,
    required this.onOpenReports,
    required this.onLogout,
  });

  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenReports;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: InventoryPalette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(
              Icons.notifications_active_outlined,
              color: InventoryPalette.accentAmber,
            ),
            title: const Text('Notifikasi Stok Menipis'),
            subtitle: const Text('Kelola peringatan dan batas stok minimum'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: onOpenNotifications,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.assessment_outlined,
              color: InventoryPalette.accentIndigo,
            ),
            title: const Text('Laporan & Ekspor PDF'),
            subtitle: const Text('Lihat grafik mutasi dan ekspor laporan'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: onOpenReports,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.logout_rounded,
              color: InventoryPalette.accentRose,
            ),
            title: const Text(
              'Logout Akun',
              style: TextStyle(
                color: InventoryPalette.accentRose,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: const Text('Keluar dari sesi Supabase Auth saat ini'),
            onTap: onLogout,
          ),
        ],
      ),
    );
  }
}
