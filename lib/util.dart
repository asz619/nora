import 'package:flutter/material.dart';

// ---------- Tanggal ----------

const namaBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String _dua(int n) => n.toString().padLeft(2, '0');

/// Kunci tanggal yyyy-mm-dd, dipakai untuk menyimpan dan membandingkan hari.
String kunciTanggal(DateTime d) => '${d.year}-${_dua(d.month)}-${_dua(d.day)}';

DateTime dariKunci(String k) {
  final p = k.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// "Kamis, 17 Desember 2026"
String tanggalPanjang(DateTime d) =>
    '${namaHari[d.weekday - 1]}, ${d.day} ${namaBulan[d.month - 1]} ${d.year}';

/// "17 Des 2026"
String tanggalPendek(DateTime d) => '${d.day} ${namaBulan[d.month - 1].substring(0, 3)} ${d.year}';

String hariLagi(String kunci) {
  final hariIni = DateTime.now();
  final n = dariKunci(kunci).difference(DateTime(hariIni.year, hariIni.month, hariIni.day)).inDays;
  if (n == 0) return 'hari ini';
  if (n == 1) return 'besok';
  if (n < 0) return '${-n} hari lalu';
  return '$n hari lagi';
}

// ---------- Mood ----------

class Mood {
  final int nilai;
  final String emoji;
  final String label;
  final Color warna;
  const Mood(this.nilai, this.emoji, this.label, this.warna);
}

const daftarMood = [
  Mood(1, '😣', 'Berat', Color(0xFF8E7CC3)),
  Mood(2, '😕', 'Kurang', Color(0xFF6FA8DC)),
  Mood(3, '😐', 'Biasa', Color(0xFFB7B7B7)),
  Mood(4, '🙂', 'Baik', Color(0xFF93C47D)),
  Mood(5, '😄', 'Senang', Color(0xFFF6B26B)),
];

Mood moodDari(num nilai) => daftarMood[nilai.round().clamp(1, 5).toInt() - 1];

// ---------- Prompt harian ----------

/// Prompt santai berbahasa Indonesia. Diganti setiap hari, sama untuk semua pengguna.
const daftarPrompt = [
  'Apa satu hal kecil yang bikin kamu senyum hari ini?',
  'Siapa orang yang paling banyak kamu ajak ngobrol hari ini? Ngobrolin apa?',
  'Pelajaran atau mata kuliah apa yang paling nyantol hari ini?',
  'Kalau hari ini jadi judul lagu, judulnya apa?',
  'Apa yang lagi bikin kamu kepikiran? Tulis aja, nggak usah rapi.',
  'Satu hal yang pengin kamu lakukan lebih baik besok.',
  'Tempat mana yang paling nyaman buat kamu belajar? Kenapa?',
  'Apa yang kamu syukuri dari teman-temanmu minggu ini?',
  'Momen paling capek hari ini, dan apa yang membantumu melewatinya?',
  'Kalau bisa ngobrol dengan dirimu setahun lalu, kamu mau bilang apa?',
  'Apa hal baru yang kamu pelajari di luar kelas hari ini?',
  'Ceritakan makanan paling enak yang kamu makan belakangan ini.',
  'Apa target kecil minggu ini? Sudah sejauh mana?',
  'Siapa guru atau dosen yang paling berkesan buat kamu? Kenapa?',
  'Apa yang bikin kamu bangga sama dirimu hari ini, sekecil apa pun?',
  'Kalau besok libur, kamu mau ngapain?',
  'Apa yang lagi kamu khawatirkan soal ujian atau tugas? Pecah jadi langkah kecil.',
  'Lagu apa yang paling sering kamu putar minggu ini?',
  'Tulis tiga kata yang menggambarkan harimu.',
  'Apa yang ingin kamu katakan tapi belum sempat kamu sampaikan ke seseorang?',
  'Hal apa yang bikin kamu merasa jadi diri sendiri?',
  'Kebiasaan kecil apa yang ingin kamu mulai?',
  'Ceritakan perjalananmu ke sekolah atau kampus hari ini.',
  'Kalau harimu punya warna, warnanya apa?',
  'Apa cita-cita yang diam-diam masih kamu simpan?',
  'Buku, film, atau video apa yang terakhir bikin kamu mikir?',
  'Apa yang kamu pelajari dari kesalahan minggu ini?',
  'Tulis surat singkat untuk dirimu yang sedang lelah.',
  'Siapa yang ingin kamu ucapkan terima kasih hari ini?',
  'Apa satu hal yang ingin kamu lepaskan sebelum tidur malam ini?',
];

String promptUntuk(DateTime d) {
  final hariKe = DateTime(d.year, d.month, d.day).difference(DateTime(2026)).inDays;
  return daftarPrompt[hariKe % daftarPrompt.length];
}

// ---------- Keamanan ----------

/// Sandi satu arah sederhana untuk PIN (FNV-1a 64-bit dengan garam), agar PIN tidak tersimpan apa adanya.
String sandikan(String pin) {
  var h = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  final mask = (BigInt.one << 64) - BigInt.one;
  for (final c in 'nora-jogja-humaniora:$pin'.codeUnits) {
    h = ((h ^ BigInt.from(c)) * prime) & mask;
  }
  return h.toRadixString(16);
}

/// Kata yang menandakan kemungkinan krisis. Bila muncul, Nora menampilkan pesan lembut dan rujukan bantuan.
const _kataKrisis = [
  'bunuh diri', 'ingin mati', 'pengen mati', 'pingin mati', 'mau mati aja', 'mending mati',
  'akhiri hidup', 'mengakhiri hidup', 'menyakiti diri', 'nyakitin diri', 'self harm', 'selfharm',
  'gak mau hidup', 'nggak mau hidup', 'tidak ingin hidup', 'capek hidup',
];

bool tandaKrisis(String teks) {
  final t = teks.toLowerCase();
  return _kataKrisis.any(t.contains);
}

Future<void> tampilkanBantuan(BuildContext context) => showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Kamu tidak sendirian 🤍'),
        content: const Text(
          'Terima kasih sudah jujur menuliskannya. Kalau perasaan ini terasa berat, '
          'ceritakan ke orang yang kamu percaya: orang tua, teman, guru BK, atau konselor kampus.\n\n'
          'Kamu juga bisa menghubungi layanan kesehatan jiwa Kemenkes di 119 ekstensi 8, '
          'atau datang ke puskesmas dan IGD terdekat bila keadaannya darurat.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Mengerti')),
        ],
      ),
    );

void kabar(BuildContext context, String pesan) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));

Future<bool> yakin(BuildContext context, String judul, String isi, {String ya = 'Hapus'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ya)),
      ],
    ),
  );
  return r ?? false;
}
