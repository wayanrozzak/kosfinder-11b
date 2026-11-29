-- 001_init.sql
-- Skema database awal KosFinder (Versi 1) dan aturan Row Level Security (RLS).
-- Catatan: File ini dijalankan secara manual oleh SE melalui Supabase SQL Editor.

-- 1. Tabel utama data kos
create table if not exists public.kos (
  id uuid primary key default gen_random_uuid(),

  -- Relasi kepemilikan ke akun pengguna di Supabase Auth (auth.users).
  -- Default auth.uid() memastikan baris baru otomatis terikat ke pengguna yang sedang login.
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,

  -- Atribut wajib data kos sesuai docs/PRD.md
  nama_kos text not null check (char_length(trim(nama_kos)) > 0),
  area text not null check (char_length(trim(area)) > 0),
  alamat text not null check (char_length(trim(alamat)) > 0),

  -- Harga bertipe numerik (bigint, bukan teks) dan wajib > 0
  harga_per_bulan bigint not null check (harga_per_bulan > 0),

  -- Jumlah kamar bilangan bulat >= 0 (nilai 0 berarti "Penuh" di aplikasi)
  jumlah_kamar integer not null check (jumlah_kamar >= 0),

  -- Fasilitas hanya boleh berasal dari 4 pilihan tetap versi 1
  fasilitas text[] not null default '{}'::text[]
    check (fasilitas <@ array['WiFi', 'AC', 'Kamar Mandi Dalam', 'Parkir']::text[]),

  -- Tipe kos hanya Putra, Putri, atau Campur
  tipe_kos text not null check (tipe_kos in ('Putra', 'Putri', 'Campur')),

  kontak_pemilik text not null check (char_length(trim(kontak_pemilik)) > 0),
  deskripsi text not null check (char_length(trim(deskripsi)) > 0),

  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Indeks untuk mempercepat filter pemilik dan pengurutan/filter harga
create index if not exists idx_kos_owner_id on public.kos (owner_id);
create index if not exists idx_kos_harga on public.kos (harga_per_bulan);

-- 2. Trigger untuk memperbarui kolom updated_at secara otomatis saat UPDATE
-- Menggunakan search_path kosong dan schema eksplisit (pg_catalog.now) demi keamanan fungsi.
create or replace function public.set_kos_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = pg_catalog.now();
  return new;
end;
$$;

drop trigger if exists trg_kos_set_updated_at on public.kos;
create trigger trg_kos_set_updated_at
before update on public.kos
for each row
execute function public.set_kos_updated_at();

-- 2b. Trigger untuk mencegah perubahan owner_id setelah data kos dibuat
-- Menjaga integritas kepemilikan bahkan jika pembaruan dijalankan dengan hak akses lebih tinggi.
create or replace function public.prevent_kos_owner_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.owner_id is distinct from old.owner_id then
    raise exception 'Kepemilikan data kos (owner_id) tidak dapat diubah setelah dibuat.';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_kos_prevent_owner_change on public.kos;
create trigger trg_kos_prevent_owner_change
before update on public.kos
for each row
execute function public.prevent_kos_owner_change();

-- 3. Aktifkan Row Level Security (RLS) pada tabel kos
-- Tanpa policy yang sesuai, seluruh akses data akan ditolak secara default.
alter table public.kos enable row level security;

-- Policy SELECT: Publik (baik belum login/anon maupun sudah login/authenticated)
-- boleh membaca seluruh data kos untuk pencarian dan halaman detail (US01, US02).
drop policy if exists "kos_select_public" on public.kos;
create policy "kos_select_public"
on public.kos
for select
to anon, authenticated
using (true);

-- Policy INSERT: Hanya pengguna yang sudah login (authenticated) yang boleh menambah kos,
-- dan owner_id pada baris baru wajib sama dengan auth.uid() miliknya (US03, US04).
drop policy if exists "kos_insert_owner" on public.kos;
create policy "kos_insert_owner"
on public.kos
for insert
to authenticated
with check (auth.uid() = owner_id);

-- Policy UPDATE: Hanya pemilik kos tersebut (auth.uid() = owner_id) yang boleh mengubah datanya,
-- dan owner_id hasil perubahan tetap harus miliknya sendiri (US04-AC3).
-- Pengguna anon atau pemilik lain ditolak oleh RLS (0 baris dapat diubah).
drop policy if exists "kos_update_owner" on public.kos;
create policy "kos_update_owner"
on public.kos
for update
to authenticated
using (auth.uid() = owner_id)
with check (auth.uid() = owner_id);

-- Policy DELETE: Hanya pemilik kos tersebut (auth.uid() = owner_id) yang boleh menghapus datanya (US04-AC3).
-- Pengguna anon atau pemilik lain ditolak oleh RLS (0 baris dapat dihapus).
drop policy if exists "kos_delete_owner" on public.kos;
create policy "kos_delete_owner"
on public.kos
for delete
to authenticated
using (auth.uid() = owner_id);

-- 4. Pengaturan hak akses SQL eksplisit (schema & table privileges)
-- Menjaga agar hak akses tingkat SQL konsisten dengan policy RLS di atas.
GRANT USAGE ON SCHEMA public TO anon, authenticated;
REVOKE ALL ON TABLE public.kos FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.kos TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.kos TO authenticated;
