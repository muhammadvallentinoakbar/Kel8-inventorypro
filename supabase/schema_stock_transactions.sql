-- =============================================================================
-- InventoryPro - Schema PostgreSQL & RPC Atomik untuk Transaksi Stok (IN/OUT)
-- Jalankan script ini di Supabase Dashboard -> SQL Editor (tab Database)
-- Prasyarat: schema_items_categories.sql sudah dijalankan terlebih dahulu.
-- =============================================================================

-- 1. Tabel stock_transactions
create table if not exists public.stock_transactions (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items(id) on delete restrict,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  tipe text not null check (tipe in ('IN', 'OUT')),
  jumlah integer not null check (jumlah > 0),
  tanggal timestamptz not null default now(),
  catatan text,
  user_name text,
  synced boolean not null default true,
  created_at timestamptz not null default now()
);

-- Indeks untuk performa pencarian & filter riwayat transaksi
create index if not exists idx_stock_transactions_user_id
  on public.stock_transactions(user_id);

create index if not exists idx_stock_transactions_item_id
  on public.stock_transactions(item_id);

create index if not exists idx_stock_transactions_tanggal
  on public.stock_transactions(tanggal desc);

create index if not exists idx_stock_transactions_tipe
  on public.stock_transactions(tipe);

-- 2. Grant akses & aktifkan Row Level Security (RLS)
grant usage on schema public to anon, authenticated;
grant select, insert on table public.stock_transactions to authenticated;

alter table public.stock_transactions enable row level security;

drop policy if exists "Users can view own stock transactions" on public.stock_transactions;
create policy "Users can view own stock transactions"
  on public.stock_transactions for select
  using (auth.uid() = user_id);

drop policy if exists "Users can insert own stock transactions" on public.stock_transactions;
create policy "Users can insert own stock transactions"
  on public.stock_transactions for insert
  with check (auth.uid() = user_id);

-- 3. Fungsi PostgreSQL (RPC) Atomik & Idempoten untuk mencatat transaksi & memperbarui stok
-- Menjamin:
-- - Idempotensi berdasarkan p_id (UUID stabil dari SQLite klien) agar sinkronisasi ulang tidak memproses transaksi dua kali
-- - Validasi jumlah > 0 dan tipe IN/OUT di sisi database
-- - Row-level lock (FOR UPDATE) pada barang agar aman terhadap transaksi bersamaan
-- - Validasi stok keluar tidak melebihi stok tersedia (stok tidak pernah negatif)
-- - Pencatatan transaksi dan pembaruan stok items berhasil/gagal secara bersamaan
drop function if exists public.record_stock_transaction(uuid, text, integer, timestamptz, text);

create or replace function public.record_stock_transaction(
  p_item_id uuid,
  p_tipe text,
  p_jumlah integer,
  p_tanggal timestamptz default now(),
  p_catatan text default null,
  p_id uuid default null
)
returns public.stock_transactions
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_user_id uuid;
  v_user_identity text;
  v_item public.items%rowtype;
  v_new_stock integer;
  v_tx public.stock_transactions%rowtype;
  v_tx_id uuid;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'Pengguna belum terautentikasi.' using errcode = '42501';
  end if;

  if p_tipe not in ('IN', 'OUT') then
    raise exception 'Tipe transaksi tidak valid. Gunakan IN atau OUT.' using errcode = '22023';
  end if;

  if p_jumlah is null or p_jumlah <= 0 then
    raise exception 'Jumlah transaksi harus lebih dari 0.' using errcode = '22023';
  end if;

  -- Cek idempotensi: jika p_id sudah ada di database untuk pengguna ini,
  -- kembalikan record lama tanpa mengubah stok lagi.
  if p_id is not null then
    select *
    into v_tx
    from public.stock_transactions
    where id = p_id
      and user_id = v_user_id
    limit 1;

    if found then
      return v_tx;
    end if;
  end if;

  -- Kunci baris item selama transaksi untuk mencegah race condition
  select *
  into v_item
  from public.items
  where id = p_item_id
    and user_id = v_user_id
    and is_active = true
  for update;

  if not found then
    raise exception 'Barang tidak ditemukan atau sudah dinonaktifkan.' using errcode = 'P0002';
  end if;

  if p_tipe = 'IN' then
    v_new_stock := v_item.stock + p_jumlah;
  else
    if v_item.stock < p_jumlah then
      raise exception 'Stok tidak mencukupi. Stok tersedia: %, diminta keluar: %.',
        v_item.stock, p_jumlah
        using errcode = 'P0001';
    end if;
    v_new_stock := v_item.stock - p_jumlah;
  end if;

  v_user_identity := coalesce(
    nullif(trim(auth.jwt() -> 'user_metadata' ->> 'full_name'), ''),
    nullif(trim(auth.jwt() ->> 'email'), ''),
    v_user_id::text
  );

  v_tx_id := coalesce(p_id, gen_random_uuid());

  insert into public.stock_transactions (
    id,
    item_id,
    user_id,
    tipe,
    jumlah,
    tanggal,
    catatan,
    user_name,
    synced
  )
  values (
    v_tx_id,
    p_item_id,
    v_user_id,
    p_tipe,
    p_jumlah,
    coalesce(p_tanggal, now()),
    nullif(trim(p_catatan), ''),
    v_user_identity,
    true
  )
  on conflict (id) do nothing
  returning * into v_tx;

  -- Jika terjadi race insert paralel dengan id yang sama, ambil record existing dan jangan ubah stok.
  if not found then
    select *
    into v_tx
    from public.stock_transactions
    where id = v_tx_id
      and user_id = v_user_id
    limit 1;
    return v_tx;
  end if;

  update public.items
  set stock = v_new_stock,
      has_transactions = true
  where id = p_item_id
    and user_id = v_user_id;

  return v_tx;
end;
$$;

grant execute on function public.record_stock_transaction(uuid, text, integer, timestamptz, text, uuid)
  to authenticated;
