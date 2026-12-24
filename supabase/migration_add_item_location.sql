-- =============================================================================
-- InventoryPro - Migrasi Tambah Kolom Lokasi GPS & Alamat pada Tabel Items
-- Aman dijalankan berulang kali (idempotent) tanpa menghapus data lama.
-- Jalankan script ini di Supabase Dashboard -> SQL Editor.
-- =============================================================================

alter table public.items
  add column if not exists latitude double precision,
  add column if not exists longitude double precision,
  add column if not exists location_address text,
  add column if not exists location_street text,
  add column if not exists location_village text,
  add column if not exists location_district text,
  add column if not exists location_city text,
  add column if not exists location_province text,
  add column if not exists location_postal_code text;
