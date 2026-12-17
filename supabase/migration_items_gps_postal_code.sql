-- =============================================================================
-- InventoryPro - Safe Migration Kolom Lokasi GPS & Kode Pos pada Tabel items
-- Jalankan script ini di Supabase Dashboard -> SQL Editor.
-- Aman dijalankan berulang kali dan tidak menghapus data yang sudah ada.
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
