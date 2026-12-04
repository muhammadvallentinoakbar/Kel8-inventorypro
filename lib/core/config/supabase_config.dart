/// Konfigurasi kredensial Supabase untuk InventoryPro.
///
/// Jangan pernah menyimpan `service_role` key atau secret key di aplikasi Flutter.
/// Gunakan hanya Project URL dan Publishable Key (atau anon key).
class SupabaseConfig {
  SupabaseConfig._();

  /// Base Project URL Supabase (tanpa suffix `/rest/v1/`).
  /// Dapat dioverride via `--dart-define=SUPABASE_URL=...`.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lsoggknpjkzjxzzixceb.supabase.co',
  );

  /// Publishable Key dari dashboard Supabase.
  /// Dapat dioverride via `--dart-define=SUPABASE_PUBLISHABLE_KEY=...`.
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_L11nO1AhObfSiUV32utoow_QnkAd0-C',
  );

  /// Mengembalikan `true` jika URL dan Publishable Key sudah diisi.
  static bool get isConfigured =>
      supabaseUrl.trim().isNotEmpty && supabasePublishableKey.trim().isNotEmpty;
}
