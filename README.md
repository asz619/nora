# Jurnal ilmiah terbuka (nama aplikasi belum final, sementara "Nora")

Aplikasi untuk menulis, mengecek keaslian, mereview, dan menerbitkan karya tulis ilmiah. Penulisnya bisa:

- **Mahasiswa S1**, sebagai jalur lulus pengganti skripsi
- **Siswa SMA**, untuk KTI, lomba, dan portofolio
- **Umum**: guru, peneliti mandiri, praktisi

Prototipe alurnya ada di artefak "Prototipe jurnal ilmiah terbuka".

## Alur

1. **Penulis** mendaftar, membuat naskah, dan menulis dengan template IMRaD. Naskah tersimpan otomatis tiap 3 detik, dan setiap simpan dicatat sebagai versi (bukti keaslian).
2. **Cek keaslian**: setiap paragraf dibandingkan dengan semua naskah lain di aplikasi (pg_trgm). Naskah boleh dikirim bila kemiripannya di bawah 20% dan penulis mencentang pernyataan keaslian.
3. **Reviewer** (dosen/guru) mengambil naskah dari antrean tanpa melihat identitas penulis. Reviewer menilai 4 aspek, boleh mengisi hasil Turnitin kampus, menulis catatan, lalu memutuskan: Terima, Revisi minor/mayor, atau Tolak.
4. Naskah yang diterima langsung muncul di **Literatur**, yang bisa dibuka siapa saja tanpa login, lengkap dengan sitasi APA.

## Biaya

| Bagian | Layanan | Biaya |
|---|---|---|
| APK Android | GitHub Actions | gratis |
| Web untuk dosen | GitHub Pages (`web.yml`) | gratis |
| Login, database | Supabase Free (500 MB DB, 50 ribu pengguna aktif/bulan) | gratis |
| Cek kemiripan internal | Postgres pg_trgm di Supabase | gratis |
| Cek ke internet | Turnitin milik kampus/sekolah reviewer | gratis bagi aplikasi |

Proyek Supabase gratis dijeda setelah 7 hari tanpa akses. `jaga-supabase.yml` mengaksesnya tiap 3 hari agar tetap aktif.

## Menyiapkan Supabase (sekali)

1. Buat akun dan proyek baru di supabase.com (region Singapore).
2. **SQL Editor** → New query → tempel seluruh isi `supabase/skema.sql` → **Run**.
3. **Authentication → URL Configuration**: isi *Site URL* dengan alamat web (`https://asz619.github.io/nora/`). Tautan konfirmasi email akan diarahkan ke sana.
4. **Settings → API**: salin *Project URL* dan *anon public key*.
5. Di GitHub repo: **Settings → Secrets and variables → Actions**, tambahkan `SUPABASE_URL` dan `SUPABASE_ANON_KEY`.
6. Build ulang (tab **Actions** → **Build APK** → Run workflow).

Anon key memang dirancang untuk berada di aplikasi; keamanan data dijaga oleh aturan RLS di `skema.sql`. **Jangan pernah** memakai *service_role key* di aplikasi atau secret build.

### Menjadikan dosen/guru sebagai reviewer

Setelah orangnya mendaftar di aplikasi, jalankan di SQL Editor:

```sql
update public.profil set peran = 'reviewer'
where id = (select id from auth.users where email = 'dosen@kampus.ac.id');
```

## Web untuk dosen

Aktifkan **Settings → Pages → Source: GitHub Actions**. Setiap push ke `main`, versi web terbit di `https://asz619.github.io/nora/`.

## Struktur

```
supabase/skema.sql        tabel, aturan akses (RLS), fungsi cek kemiripan, kirim, review
lib/
  main.dart               inisialisasi Supabase, gerbang login
  db.dart                 konfigurasi, model, template IMRaD, syarat per jenis penulis, akses data
  ui.dart                 komponen kecil bersama
  screens/
    masuk.dart            masuk/daftar (pilih Mahasiswa/Siswa SMA/Umum), cari literatur tanpa login
    rumah.dart            tab: Naskahku, Review (khusus reviewer), Literatur, Akun
    naskah_daftar.dart    daftar naskah + syarat/target sesuai jenis penulis
    naskah_edit.dart      editor IMRaD, simpan otomatis, bukti keaslian
    cek.dart              hasil cek keaslian, pernyataan, kirim
    review.dart           antrean dan form review
    pustaka.dart          pencarian dan baca artikel, salin sitasi
    akun.dart             profil, keluar
```

Nama aplikasi dan nama jurnal diatur di `lib/db.dart` (`namaAplikasi`, `namaJurnal`).

## Build APK

Push ke `main` → tab **Actions** → **Build APK** → artifact **nora-apk** (pasang di HP) atau **nora-aab** (Play Console). Kunci rilis Play Store: lihat workflow **Buat kunci upload (sekali saja)**, langkahnya sama dengan proyek tebak-tebakan.

## Sebelum rilis publik

- Tentukan nama aplikasi dan application ID final (sekarang `com.norajurnal.nora`). ID tidak bisa diganti setelah upload pertama.
- Pengguna SMA umumnya di bawah 18 tahun: periksa kewajiban UU PDP soal persetujuan orang tua.
- Agar artikel diakui untuk kelulusan, terbitannya perlu ber-ISSN (jurnal sendiri atau jurnal mitra). Lihat dokumen konsep.
