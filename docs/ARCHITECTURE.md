# Arsitektur Aplikasi KosFinder (Versi 1)

## 1. Arsitektur dan Tanggung Jawab Komponen
Aplikasi menggunakan pola berlapis sederhana **Screen → Provider → Repository → Supabase** sesuai aturan paling sederhana untuk memenuhi `docs/PRD.md`:

| Lapisan | Lokasi | Tanggung Jawab | User Story |
|---|---|---|---|
| **Screen** | `lib/screens/` | Menampilkan UI, form & validasi input lokal, state *loading*/kosong/error + tombol `"Coba Lagi"`, dialog konfirmasi hapus, dan navigasi. Tidak memanggil Supabase langsung. | `US01`–`US04` |
| **Provider** | `lib/providers/` | Mengelola state UI (`ChangeNotifier`) untuk daftar kos publik, pencarian/filter (`min <= maks`), sesi login pemilik, dan CRUD kos pemilik. | `US01`–`US04` |
| **Repository** | `lib/repositories/` | Mengakses SDK Supabase, memetakan baris database ke model `Kos`, dan menerjemahkan error jaringan/RLS menjadi pesan aman bagi pengguna. | `US01`–`US04` |
| **Model & Config** | `lib/models/`, `lib/config/` | Model `Kos` (9 atribut wajib + `ownerId`) serta pembacaan `SUPABASE_URL` dan `SUPABASE_ANON_KEY` via `--dart-define`. | `US01`–`US04` |
| **Supabase** | Backend | PostgreSQL (`public.kos`), Supabase Auth (email & password), dan Row Level Security (RLS) untuk otorisasi kepemilikan data. | `US01`–`US04` |

## 2. Daftar Screen dan Alur Navigasi
- **`KosListScreen` (Beranda Publik — `US01`, `US02`):** Menampilkan kartu kos (nama, area, harga), kolom cari nama/area (*case-insensitive*), panel filter harga min–maks & 4 fasilitas tetap, tombol ke detail kos, menu masuk/kelola pemilik, dan halaman About.
- **`KosDetailScreen` (`US01`):** Menampilkan 9 atribut wajib kos, status `"Penuh"` bila `jumlah_kamar == 0`, serta nomor kontak sebagai teks.
- **`AuthScreen` (`US03`):** Form login dan register pemilik kos (email & password).
- **`OwnerKosListScreen` (`US03`, `US04`):** Daftar kos milik pemilik yang sedang login, tombol tambah, ubah, hapus (dengan dialog konfirmasi), dan logout.
- **`KosFormScreen` (`US04`):** Form tambah/ubah kos dengan validasi 9 field wajib, harga `> 0`, kamar bulat `>= 0`, dan 4 checkbox fasilitas tetap.
- **`AboutScreen` (`AGENTS.md`):** Menampilkan identitas aplikasi `2415051111 - Wayan Muizul Rozzak`.

**Alur Navigasi:** `KosListScreen` → `KosDetailScreen` | `AboutScreen` | (`AuthScreen` bila belum login → `OwnerKosListScreen` → `KosFormScreen`).

## 3. Rancangan Database dan Aturan Akses
Seluruh data kos disimpan pada satu tabel **`public.kos`** (definisi lengkap pada `supabase/migrations/001_init.sql`):
- **Kolom:** `id` (`uuid`, PK), `owner_id` (`uuid`, FK ke `auth.users(id)` `ON DELETE CASCADE`, default `auth.uid()`), `nama_kos` (`text`), `area` (`text`), `alamat` (`text`), `harga_per_bulan` (`bigint`, `> 0`), `jumlah_kamar` (`integer`, `>= 0`), `fasilitas` (`text[]`, subset dari `'WiFi'`, `'AC'`, `'Kamar Mandi Dalam'`, `'Parkir'`), `tipe_kos` (`text`: `'Putra' | 'Putri' | 'Campur'`), `kontak_pemilik` (`text`), `deskripsi` (`text`), `created_at` & `updated_at` (`timestamptz`).
- **Aturan Akses (RLS pada `public.kos`):**
  - **Baca (`SELECT`):** Terbuka untuk `anon` dan `authenticated` (`USING (true)`) agar calon penyewa tanpa login maupun pemilik dapat melihat daftar dan detail (`US01`, `US02`).
  - **Tambah (`INSERT`):** Hanya `authenticated` dengan `WITH CHECK (auth.uid() = owner_id)` (`US03`, `US04`).
  - **Ubah (`UPDATE`):** Hanya `authenticated` pemilik baris (`USING (auth.uid() = owner_id)` dan `WITH CHECK (auth.uid() = owner_id)`) (`US04-AC3`).
  - **Hapus (`DELETE`):** Hanya `authenticated` pemilik baris (`USING (auth.uid() = owner_id)`) (`US04-AC3`).
  - Pengguna yang belum login (`anon`) ditolak melakukan `INSERT`, `UPDATE`, atau `DELETE`. Bila pemilik lain mengirim permintaan ubah/hapus langsung ke backend, RLS memblokir perubahan (0 baris terdampak) dan repository menampilkan pesan `"Anda tidak memiliki izin untuk melakukan tindakan ini"`.

## 4. Konfigurasi Supabase (`--dart-define`)
- Aplikasi membaca `SUPABASE_URL` dan `SUPABASE_ANON_KEY` melalui `String.fromEnvironment(...)` saat build/run—tidak pernah di-*hardcode*, tidak disimpan di file `.env` yang ter-commit, dan tidak pernah memakai `service_role` key.
- Contoh menjalankan secara lokal:
  `flutter run --dart-define=SUPABASE_URL=https://PROJECT_ID.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY`

## 5. Rencana Build APK dan GitHub Release
1. Pastikan `flutter analyze` bersih dan seluruh `flutter test` lulus.
2. Build APK dengan menyuntikkan konfigurasi via `--dart-define`:
   `flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` (atau `--debug` bila keystore signing rilis belum tersedia, dengan alasan dicatat).
3. Jangan memasukkan file `.apk` atau key asli ke repository; buat tag `v0.1.0`, push tag ke GitHub, lalu unggah APK dari `build/app/outputs/flutter-apk/` ke halaman **GitHub Releases**.

## 6. Package yang Digunakan
| Package | Alasan Penggunaan | User Story |
|---|---|---|
| `provider` | State management sederhana (`ChangeNotifier` & `Consumer`) sesuai aturan `AGENTS.md`. | `US01`–`US04` |
| `supabase_flutter` | Klien resmi Flutter untuk query PostgreSQL (`public.kos`), Auth email/password, dan sesi pengguna dengan RLS. | `US01`–`US04` |
| `flutter_test` (dev) | Unit test dan widget test logika provider, repository, dan validasi form. | `US01`–`US04` |
