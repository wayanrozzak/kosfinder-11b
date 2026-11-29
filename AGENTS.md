# AGENTS.md — Aturan Kerja Agen AI untuk KosFinder

## 1. Konteks Proyek
- **KosFinder** adalah aplikasi mobile pencarian dan pengelolaan kos berbasis **Flutter** dan **Supabase**.
- Dokumen acuan utama:
  - `docs/PRD.md` (kebutuhan, scope versi 1, user stories, acceptance criteria, NFR)
  - `docs/ARCHITECTURE.md` (desain arsitektur dan konfigurasi — *akan dibuat pada tahap berikutnya*)
  - `docs/TASKS.md` (daftar task per vertical slice — *akan dibuat pada tahap berikutnya*)
- Jika salah satu dokumen acuan belum tersedia, **jangan mengarang atau mengasumsikan isinya**.

## 2. Aturan Kerja
- Kerjakan **satu task per permintaan**.
- **Jangan mengubah file di luar cakupan task** yang sedang disetujui.
- Untuk perubahan besar, buat rencana terlebih dahulu dan **tunggu persetujuan** sebelum mengeksekusi.
- Pilih **solusi paling sederhana** yang memenuhi kebutuhan pada `docs/PRD.md`.
- **Jangan menambah atau memperbarui package** (`pubspec.yaml`) tanpa persetujuan pengguna.
- **Jangan melakukan `git commit` atau `git push`** tanpa persetujuan pengguna.

## 3. Teknologi
- **Bahasa & Framework:** Flutter dan Dart.
- **State Management:** Provider.
- **Backend & Autentikasi:** Supabase (Database PostgreSQL, Auth, dan Row Level Security).

## 4. Keamanan
- **Jangan menulis API key, password, token, atau rahasia lainnya** di source code maupun repository.
- **`service_role` key tidak boleh digunakan** di aplikasi Flutter.
- Konfigurasi koneksi Supabase (`SUPABASE_URL` dan `SUPABASE_ANON_KEY`) wajib dibaca melalui **`--dart-define`**, bukan ditulis langsung di kode.
- Hak akses data (termasuk kepemilikan kos oleh masing-masing pemilik) **wajib ditegakkan melalui Row Level Security (RLS) di Supabase**.
- **Jangan menganggap penyembunyian tombol di antarmuka sebagai pengganti keamanan backend.**

## 5. Git
- **Satu task menghasilkan satu commit** (setelah disetujui oleh pengguna).
- Pesan commit wajib mencantumkan **ID task** jika task sudah memiliki ID (contoh: `T03: daftar kos publik (US01-AC1)`).
- **Jangan memasukkan file rahasia** (seperti `.env`, `.env.*`, key, atau kredensial) ke dalam commit.

## 6. Definition of Done
Sebuah task implementasi dianggap selesai apabila seluruh hal berikut terpenuhi:
- `flutter analyze` berhasil dijalankan tanpa issue.
- `flutter test` lulus seluruhnya.
- Aplikasi dijalankan dan diperiksa pada device/emulator yang tersedia.
- Hasil pekerjaan dan daftar file yang berubah dilaporkan secara jelas.
- Semua skenario atau bagian yang **belum diuji** disebutkan secara jujur.

## 7. Identitas Aplikasi
- Halaman **About** pada aplikasi KosFinder nanti wajib menampilkan identitas:
  `2415051111 - Wayan Muizul Rozzak`
