-- =============================================================================
-- InventoryPro - Schema PostgreSQL untuk Categories, Items, dan RLS
-- Jalankan script ini di Supabase Dashboard -> SQL Editor
-- =============================================================================

-- 1. Tabel categories
create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  description text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Indeks untuk categories
create index if not exists idx_categories_user_id
  on public.categories(user_id);

create unique index if not exists idx_categories_user_name_unique
  on public.categories(user_id, lower(name));

-- 2. Tabel items
create table if not exists public.items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  sku text not null,
  unit text not null,
  stock integer not null default 0 check (stock >= 0),
  min_stock integer not null default 0 check (min_stock >= 0),
  rack_location text,
  latitude double precision,
  longitude double precision,
  location_address text,
  location_street text,
  location_village text,
  location_district text,
  location_city text,
  location_province text,
  location_postal_code text,
  image_url text,
  is_active boolean not null default true,
  has_transactions boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Pastikan kolom lokasi GPS tersedia jika tabel items sudah dibuat sebelumnya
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

-- Indeks untuk items
create index if not exists idx_items_user_id
  on public.items(user_id);

create index if not exists idx_items_category_id
  on public.items(category_id);

create index if not exists idx_items_is_active
  on public.items(is_active);

create index if not exists idx_items_name
  on public.items(name);

create unique index if not exists idx_items_user_sku_active_unique
  on public.items(user_id, lower(sku))
  where is_active = true;

-- 3. Trigger otomatis untuk updated_at
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_categories_updated_at on public.categories;
create trigger trg_categories_updated_at
  before update on public.categories
  for each row
  execute function public.set_updated_at();

drop trigger if exists trg_items_updated_at on public.items;
create trigger trg_items_updated_at
  before update on public.items
  for each row
  execute function public.set_updated_at();

-- 4. Aktifkan Row Level Security (RLS) & Grant akses ke role authenticated
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on table public.categories to authenticated;
grant select, insert, update, delete on table public.items to authenticated;

alter table public.categories enable row level security;
alter table public.items enable row level security;

-- Kebijakan RLS untuk categories
drop policy if exists "Users can view own categories" on public.categories;
create policy "Users can view own categories"
  on public.categories for select
  using (auth.uid() = user_id);

drop policy if exists "Users can insert own categories" on public.categories;
create policy "Users can insert own categories"
  on public.categories for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own categories" on public.categories;
create policy "Users can update own categories"
  on public.categories for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete own categories" on public.categories;
create policy "Users can delete own categories"
  on public.categories for delete
  using (auth.uid() = user_id);

-- Kebijakan RLS untuk items
drop policy if exists "Users can view own items" on public.items;
create policy "Users can view own items"
  on public.items for select
  using (auth.uid() = user_id);

drop policy if exists "Users can insert own items" on public.items;
create policy "Users can insert own items"
  on public.items for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own items" on public.items;
create policy "Users can update own items"
  on public.items for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete own items" on public.items;
create policy "Users can delete own items"
  on public.items for delete
  using (auth.uid() = user_id);

-- 5. Storage Bucket untuk foto barang (opsional jika menggunakan fitur upload foto)
insert into storage.buckets (id, name, public)
values ('item-images', 'item-images', true)
on conflict (id) do nothing;

drop policy if exists "Authenticated users can upload item images" on storage.objects;
create policy "Authenticated users can upload item images"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'item-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Public can view item images" on storage.objects;
create policy "Public can view item images"
  on storage.objects for select
  using (bucket_id = 'item-images');

drop policy if exists "Users can update own item images" on storage.objects;
create policy "Users can update own item images"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'item-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users can delete own item images" on storage.objects;
create policy "Users can delete own item images"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'item-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
