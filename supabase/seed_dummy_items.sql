-- =============================================================================
-- InventoryPro - Seed 15 Data Dummy Barang & Kategori untuk Pengujian
-- Jalankan script ini di Supabase Dashboard -> SQL Editor
-- Pastikan Anda sudah menjalankan schema_items_categories.sql dan sudah
-- memiliki minimal 1 akun terdaftar (Register di aplikasi).
-- =============================================================================

DO $$
DECLARE
  v_user_id uuid;
  v_cat_elektronik uuid;
  v_cat_atk uuid;
  v_cat_gudang uuid;
  v_cat_kemasan uuid;
  v_cat_aksesoris uuid;
BEGIN
  -- Ambil user pertama dari auth.users.
  -- Jika punya lebih dari 1 akun, ganti menjadi:
  -- SELECT id INTO v_user_id FROM auth.users WHERE email = 'email_anda@contoh.com' LIMIT 1;
  SELECT id INTO v_user_id
  FROM auth.users
  ORDER BY created_at ASC
  LIMIT 1;

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Belum ada pengguna di auth.users. Silakan Register akun di aplikasi terlebih dahulu.';
  END IF;

  -- 1. Insert 5 Kategori (idempotent)
  INSERT INTO public.categories (user_id, name, description)
  VALUES
    (v_user_id, 'Elektronik', 'Perangkat elektronik dan mesin kantor'),
    (v_user_id, 'ATK & Kantor', 'Alat tulis dan kebutuhan administrasi kantor'),
    (v_user_id, 'Perlengkapan Gudang', 'Alat operasional dan keselamatan gudang'),
    (v_user_id, 'Kemasan & Packing', 'Material pengemasan dan pengiriman barang'),
    (v_user_id, 'Aksesoris IT', 'Kabel, peripheral, dan aksesoris komputer')
  ON CONFLICT (user_id, lower(name)) DO NOTHING;

  SELECT id INTO v_cat_elektronik FROM public.categories WHERE user_id = v_user_id AND lower(name) = 'elektronik' LIMIT 1;
  SELECT id INTO v_cat_atk FROM public.categories WHERE user_id = v_user_id AND lower(name) = 'atk & kantor' LIMIT 1;
  SELECT id INTO v_cat_gudang FROM public.categories WHERE user_id = v_user_id AND lower(name) = 'perlengkapan gudang' LIMIT 1;
  SELECT id INTO v_cat_kemasan FROM public.categories WHERE user_id = v_user_id AND lower(name) = 'kemasan & packing' LIMIT 1;
  SELECT id INTO v_cat_aksesoris FROM public.categories WHERE user_id = v_user_id AND lower(name) = 'aksesoris it' LIMIT 1;

  -- 2. Insert 15 Barang Dummy (campuran Stok Aman & Stok Menipis, serta has_transactions)
  INSERT INTO public.items (
    user_id, category_id, name, sku, unit, stock, min_stock, rack_location, is_active, has_transactions
  )
  VALUES
    -- Elektronik (3)
    (v_user_id, v_cat_elektronik, 'Barcode Scanner Wireless', 'ELK-SCN-001', 'unit', 12, 5, 'Rak A-01', true, true),
    (v_user_id, v_cat_elektronik, 'Printer Thermal Resi 80mm', 'ELK-PRT-002', 'unit', 3, 5, 'Rak A-02', true, true),
    (v_user_id, v_cat_elektronik, 'Timbangan Digital 30kg', 'ELK-TMB-003', 'unit', 8, 3, 'Rak A-03', true, false),

    -- ATK & Kantor (3)
    (v_user_id, v_cat_atk, 'Kertas HVS A4 80gsm', 'ATK-HVS-004', 'rim', 45, 15, 'Rak B-01', true, false),
    (v_user_id, v_cat_atk, 'Spidol Permanen Hitam', 'ATK-SPD-005', 'box', 4, 6, 'Rak B-02', true, false),
    (v_user_id, v_cat_atk, 'Buku Nota Surat Jalan 3 Ply', 'ATK-NTA-006', 'pack', 20, 8, 'Rak B-03', true, false),

    -- Perlengkapan Gudang (3)
    (v_user_id, v_cat_gudang, 'Troli Barang Lipat 150kg', 'GDG-TRL-007', 'unit', 6, 2, 'Zona C-01', true, false),
    (v_user_id, v_cat_gudang, 'Sarung Tangan Kerja Safety', 'GDG-SRG-008', 'pasang', 25, 10, 'Rak C-02', true, false),
    (v_user_id, v_cat_gudang, 'Rompi Safety Reflektif', 'GDG-RMP-009', 'pcs', 2, 5, 'Rak C-03', true, false),

    -- Kemasan & Packing (3)
    (v_user_id, v_cat_kemasan, 'Lakban Bening 48mm x 90m', 'KMS-LKB-010', 'roll', 60, 20, 'Rak D-01', true, true),
    (v_user_id, v_cat_kemasan, 'Bubble Wrap 125cm x 50m', 'KMS-BBL-011', 'roll', 4, 5, 'Zona D-02', true, false),
    (v_user_id, v_cat_kemasan, 'Kardus Packing 30x20x15 cm', 'KMS-KRD-012', 'pcs', 120, 30, 'Rak D-03', true, false),

    -- Aksesoris IT (3)
    (v_user_id, v_cat_aksesoris, 'Kabel LAN Cat6 5 Meter', 'AKS-LAN-013', 'pcs', 18, 5, 'Rak E-01', true, false),
    (v_user_id, v_cat_aksesoris, 'Mouse Wireless Ergonomis', 'AKS-MSE-014', 'pcs', 3, 4, 'Rak E-02', true, false),
    (v_user_id, v_cat_aksesoris, 'Flashdisk USB 3.0 64GB', 'AKS-FSH-015', 'pcs', 14, 5, 'Rak E-03', true, false)
  ON CONFLICT (user_id, lower(sku)) WHERE is_active = true DO NOTHING;
END $$;
