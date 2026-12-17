import 'package:supabase_flutter/supabase_flutter.dart';

/// Diisi saat build: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Nama aplikasi dan jurnal belum final; ganti di sini.
const namaAplikasi = String.fromEnvironment('NAMA_APLIKASI', defaultValue: 'Nora');
const namaJurnal = String.fromEnvironment('NAMA_JURNAL', defaultValue: '[Nama Jurnal]');

/// Batas kemiripan agar naskah boleh dikirim ke reviewer (harus sama dengan skema.sql).
const batasKemiripan = 20;

SupabaseClient get db => Supabase.instance.client;
String? get uid => db.auth.currentUser?.id;

// ---------- Kategori penulis ----------

const kategoriLabel = {'mahasiswa': 'Mahasiswa', 'sma': 'Siswa SMA', 'umum': 'Umum'};

const daftarBidang = [
  'Pendidikan',
  'Ekonomi & Bisnis',
  'Kesehatan',
  'Sosial & Humaniora',
  'Hukum',
  'Sains & Teknologi',
  'Agama',
  'Lainnya',
];

/// Template IMRaD. Kunci disimpan di kolom jsonb `bagian`.
const templateBagian = [
  ('abstrak', 'Abstrak', 'Ringkas tujuan, metode, hasil, dan kesimpulan dalam 150–250 kata.'),
  ('pendahuluan', 'Pendahuluan', 'Latar belakang, masalah, tujuan, dan kajian singkat penelitian terdahulu.'),
  ('metode', 'Metode', 'Jenis penelitian, subjek/sampel, instrumen, dan cara analisis data.'),
  ('hasil', 'Hasil', 'Temuan utama, boleh disertai angka atau tabel ringkas.'),
  ('pembahasan', 'Pembahasan', 'Makna temuan, perbandingan dengan penelitian lain, dan keterbatasan.'),
  ('kesimpulan', 'Kesimpulan', 'Jawaban atas tujuan penelitian dan saran.'),
  ('pustaka', 'Daftar Pustaka', 'Satu rujukan per baris, format APA.'),
];

/// Syarat per jenis penulis. Kode: ok (selalu dianggap terpenuhi oleh penulis), cek, terbit, prodi.
const syaratKategori = {
  'mahasiswa': (
    'Syarat lulus jalur jurnal (pengganti skripsi)',
    'Daftar syarat mengikuti aturan prodi masing-masing.',
    [
      ('Judul disetujui dosen pembimbing', 'luar'),
      ('Naskah lengkap sesuai template', 'lengkap'),
      ('Lolos cek keaslian (< 20%)', 'cek'),
      ('Lolos review sejawat', 'terbit'),
      ('Letter of Acceptance / terbit', 'terbit'),
      ('Diunggah ke prodi sebagai tugas akhir', 'luar'),
    ],
  ),
  'sma': (
    'Target karya tulis ilmiah',
    'Cocok untuk tugas KTI, lomba, dan portofolio masuk kampus.',
    [
      ('Topik disetujui guru pembimbing', 'luar'),
      ('Naskah lengkap sesuai template', 'lengkap'),
      ('Lolos cek keaslian (< 20%)', 'cek'),
      ('Lolos review', 'terbit'),
      ('Terbit dan dapat sertifikat publikasi', 'terbit'),
    ],
  ),
  'umum': (
    'Target publikasi',
    'Untuk guru, peneliti mandiri, praktisi, dan siapa pun yang ingin menerbitkan tulisan ilmiah.',
    [
      ('Naskah lengkap sesuai template', 'lengkap'),
      ('Lolos cek keaslian (< 20%)', 'cek'),
      ('Lolos review sejawat', 'terbit'),
      ('Terbit di jurnal ber-ISSN', 'terbit'),
    ],
  ),
};

// ---------- Model ----------

class Profil {
  final String id;
  final String nama;
  final String kategori;
  final String instansi;
  final String peran;

  Profil(this.id, this.nama, this.kategori, this.instansi, this.peran);

  bool get reviewer => peran == 'reviewer' || peran == 'admin';

  factory Profil.dari(Map<String, dynamic> j) => Profil(
        j['id'] as String,
        (j['nama'] ?? '') as String,
        (j['kategori'] ?? 'umum') as String,
        (j['instansi'] ?? '') as String,
        (j['peran'] ?? 'penulis') as String,
      );
}

class Naskah {
  final String id;
  String judul;
  String bidang;
  String jenjang;
  String kataKunci;
  Map<String, String> bagian;
  final String status;
  final double? kemiripan;
  final DateTime? dicekPada;
  final DateTime diubah;
  final int putaran;
  final String? catatanReviewer;
  final String? penulisNama;
  final DateTime? terbitPada;
  final String? reviewerId;

  Naskah({
    required this.id,
    required this.judul,
    required this.bidang,
    required this.jenjang,
    required this.kataKunci,
    required this.bagian,
    required this.status,
    required this.kemiripan,
    required this.dicekPada,
    required this.diubah,
    required this.putaran,
    required this.catatanReviewer,
    required this.penulisNama,
    required this.terbitPada,
    required this.reviewerId,
  });

  factory Naskah.dari(Map<String, dynamic> j) {
    DateTime? t(String k) => j[k] == null ? null : DateTime.parse(j[k] as String).toLocal();
    final b = (j['bagian'] as Map?) ?? {};
    return Naskah(
      id: j['id'] as String,
      judul: (j['judul'] ?? '') as String,
      bidang: (j['bidang'] ?? 'Lainnya') as String,
      jenjang: (j['jenjang'] ?? 'umum') as String,
      kataKunci: (j['kata_kunci'] ?? '') as String,
      bagian: b.map((k, v) => MapEntry(k.toString(), (v ?? '').toString())),
      status: (j['status'] ?? 'draf') as String,
      kemiripan: (j['kemiripan'] as num?)?.toDouble(),
      dicekPada: t('dicek_pada'),
      diubah: t('diubah') ?? DateTime.now(),
      putaran: (j['putaran'] as num?)?.toInt() ?? 1,
      catatanReviewer: j['catatan_reviewer'] as String?,
      penulisNama: j['penulis_nama'] as String?,
      terbitPada: t('terbit_pada'),
      reviewerId: j['reviewer_id'] as String?,
    );
  }

  bool get bisaDiubah => status == 'draf' || status == 'revisi';

  int get jumlahKata {
    var n = 0;
    bagian.forEach((k, v) {
      if (k != 'pustaka') n += hitungKata(v);
    });
    return n;
  }

  bool get lengkap => templateBagian.every((b) => hitungKata(bagian[b.$1] ?? '') >= (b.$1 == 'pustaka' ? 3 : 30));

  /// Cek keaslian masih berlaku bila dijalankan setelah perubahan terakhir.
  bool get cekBerlaku => dicekPada != null && !dicekPada!.isBefore(diubah);

  bool get lolosCek => cekBerlaku && (kemiripan ?? 100) < batasKemiripan;

  /// Sitasi gaya APA sederhana.
  String get sitasi {
    final tahun = terbitPada?.year ?? DateTime.now().year;
    final nama = (penulisNama ?? '').trim();
    return '${nama.isEmpty ? 'Anonim' : nama}. ($tahun). $judul. $namaJurnal.';
  }
}

int hitungKata(String s) => s.trim().isEmpty ? 0 : s.trim().split(RegExp(r'\s+')).length;

const statusLabel = {
  'draf': 'Draf',
  'review': 'Sedang direview',
  'revisi': 'Perlu revisi',
  'terbit': 'Diterima & terbit',
  'ditolak': 'Ditolak',
};

// ---------- Akses data ----------

class Data {
  static Future<Profil?> profilSaya() async {
    final id = uid;
    if (id == null) return null;
    final r = await db.from('profil').select().eq('id', id).maybeSingle();
    return r == null ? null : Profil.dari(r);
  }

  static Future<void> ubahProfil({required String nama, required String kategori, required String instansi}) =>
      db.from('profil').update({'nama': nama, 'kategori': kategori, 'instansi': instansi}).eq('id', uid!);

  static Future<List<Naskah>> naskahSaya() async {
    final r = await db.from('naskah').select().eq('penulis_id', uid!).order('diubah', ascending: false);
    return r.map(Naskah.dari).toList();
  }

  static Future<Naskah> naskah(String id) async =>
      Naskah.dari(await db.from('naskah').select().eq('id', id).single());

  static Future<Naskah> buatNaskah({required String judul, required String bidang, required String jenjang}) async {
    final r = await db
        .from('naskah')
        .insert({'judul': judul, 'bidang': bidang, 'jenjang': jenjang, 'bagian': <String, String>{}})
        .select()
        .single();
    return Naskah.dari(r);
  }

  static Future<void> hapusNaskah(String id) => db.from('naskah').delete().eq('id', id);

  /// Simpan isi naskah dan catat versi bagian yang berubah.
  static Future<void> simpanNaskah(Naskah n, List<Map<String, dynamic>> versi) async {
    await db.from('naskah').update({
      'judul': n.judul,
      'bidang': n.bidang,
      'kata_kunci': n.kataKunci,
      'bagian': n.bagian,
    }).eq('id', n.id);
    if (versi.isNotEmpty) await db.from('naskah_versi').insert(versi);
  }

  static Future<Map<String, dynamic>> cekKemiripan(String id) async =>
      Map<String, dynamic>.from(await db.rpc('cek_kemiripan', params: {'p_naskah': id}) as Map);

  static Future<Map<String, dynamic>> statistik(String id) async {
    final r = await db.rpc('statistik_penulisan', params: {'p_naskah': id});
    return r == null ? {} : Map<String, dynamic>.from(r as Map);
  }

  static Future<void> kirim(String id) => db.rpc('kirim_naskah', params: {'p_naskah': id, 'p_pernyataan': true});

  static Future<List<Naskah>> antreanReview() async {
    final r = await db
        .from('naskah')
        .select()
        .eq('status', 'review')
        .or('reviewer_id.is.null,reviewer_id.eq.${uid!}')
        .order('diubah');
    return r.map(Naskah.dari).toList();
  }

  static Future<void> ambil(String id) => db.rpc('ambil_naskah', params: {'p_naskah': id});

  static Future<void> putuskan(
          {required String id,
          required Map<String, int> skor,
          required String catatan,
          required String keputusan,
          double? turnitin}) =>
      db.rpc('putuskan', params: {
        'p_naskah': id,
        'p_skor': skor,
        'p_catatan': catatan,
        'p_keputusan': keputusan,
        'p_turnitin': turnitin,
      });

  static Future<List<Naskah>> cariLiteratur({String kata = '', String? bidang, String? jenjang}) async {
    var q = db.from('naskah').select().eq('status', 'terbit');
    if (bidang != null) q = q.eq('bidang', bidang);
    if (jenjang != null) q = q.eq('jenjang', jenjang);
    final k = kata.trim().replaceAll(RegExp(r'[,()%*]'), ' ');
    if (k.isNotEmpty) {
      q = q.or('judul.ilike.%$k%,kata_kunci.ilike.%$k%,penulis_nama.ilike.%$k%');
    }
    final r = await q.order('terbit_pada', ascending: false).limit(50);
    return r.map(Naskah.dari).toList();
  }
}

/// Pesan galat yang ramah dari Supabase.
String pesanGalat(Object e) {
  if (e is PostgrestException) return e.message;
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Email atau kata sandi salah.';
    if (m.contains('already registered')) return 'Email ini sudah terdaftar. Silakan masuk.';
    if (m.contains('email not confirmed')) return 'Email belum dikonfirmasi. Cek kotak masuk email Anda.';
    return e.message;
  }
  return 'Terjadi kesalahan. Periksa koneksi internet lalu coba lagi.';
}
