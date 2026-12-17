# Nora

Aplikasi jurnal berbahasa Indonesia untuk pelajar SMA dan mahasiswa. Versi ini adalah MVP sesuai roadmap bulan 3–4 di dokumen konsep: **sepenuhnya offline**, semua data hanya tersimpan di HP pengguna.

## Fitur versi 0.1

| Tab | Isi |
|---|---|
| **Hari Ini** | Jurnal 1 Menit: prompt harian (30 prompt bergilir) + mood 5 tingkat + tulisan. Penghitung "x dari 7 hari menulis minggu ini" yang tidak menghukum bila bolong. Agenda terdekat dan riwayat tulisan. |
| **Kalender** | Kalender Akademik: ujian, deadline tugas, pelajaran, kegiatan. Setiap tanggal diwarnai sesuai mood. Kartu *Pola mood & jadwal* membandingkan mood H-1/hari H ujian dengan hari biasa. |
| **Belajar** | Study Log: timer Pomodoro 15/25/45 menit, catatan setelah sesi, rekap 30 hari per mapel, dan halaman rekap per mapel untuk dibaca ulang sebelum ujian. |
| **Lainnya** | Surat Masa Depan (terkunci sampai tanggalnya), nama panggilan, kunci PIN, salin/pulihkan cadangan, info layanan bantuan. |

Keamanan dan keselamatan:

- **PIN 4 angka**: diminta saat aplikasi dibuka dan setelah 30 detik di latar belakang. PIN disimpan dalam bentuk sandi satu arah.
- **Protokol krisis**: bila tulisan mengandung kata seperti "ingin mati" atau "menyakiti diri", Nora menampilkan pesan lembut dan rujukan ke layanan kesehatan jiwa (119 ext 8). Daftar kata ada di `lib/util.dart` (`_kataKrisis`).

## Belum ada di versi ini

Sesuai konsep, fitur berikut menunggu backend/server: cadangan cloud, Circle, ruang berbagi tulisan publik, cek orisinalitas, Teman Refleksi AI, Jurnal Suara, Premium/pembayaran, Rekap Semester untuk Instagram, ekspor PDF, foto di jurnal, dan pengingat harian (notifikasi).

## Struktur

```
lib/
  main.dart            tema, bahasa Indonesia, gerbang PIN
  data.dart            model (Entri, Agenda, SesiBelajar, Surat) + penyimpanan JSON lokal (Gudang)
  util.dart            tanggal, mood, prompt harian, PIN, deteksi krisis
  screens/
    rumah.dart         navigasi 4 tab
    hari_ini.dart      beranda Jurnal 1 Menit
    tulis.dart         menulis/mengubah entri, pilihan mood
    kalender.dart      Kalender Akademik + pola mood
    belajar.dart       Pomodoro + Study Log
    surat.dart         Surat Masa Depan
    lainnya.dart       pengaturan, PIN, cadangan
    kunci.dart         papan PIN
```

Data tersimpan di `nora.json` dalam folder pribadi aplikasi. Mengganti prompt harian cukup mengubah `daftarPrompt` di `lib/util.dart`.

## Build APK (tanpa Android Studio)

Sama seperti proyek tebak-tebakan:

1. Push folder ini ke repo GitHub (branch `main`).
2. Tab **Actions** → **Build APK**, tunggu 5–10 menit.
3. Unduh artifact **nora-apk** (pasang di HP) atau **nora-aab** (untuk Play Console). Artifact disimpan 3 hari.

Untuk rilis Play Store, isi secret `KEYSTORE_PASSWORD` dan `KEY_ALIAS`, jalankan workflow **Buat kunci upload (sekali saja)**, lalu simpan isi `KEYSTORE_BASE64.txt` ke secret `KEYSTORE_BASE64`. Langkah lengkapnya sama dengan README tebak-tebakan.

## Sebelum rilis

- Application ID sementara `com.norajurnal.nora` (nama brand belum final). Ganti `--org` di `build-apk.yml` setelah brand diputuskan, karena ID ini tidak bisa diganti setelah upload pertama.
- Ikon aplikasi: taruh folder `mipmap-*` di `grafis/android-res/`. Bila folder itu ada, workflow menyalinnya otomatis.
- Pengguna SMA umumnya di bawah 18 tahun. Periksa kewajiban UU PDP dan kebijakan *Families* Google Play sebelum rilis publik.
