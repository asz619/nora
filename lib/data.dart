import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'util.dart';

/// Satu entri Jurnal 1 Menit.
class Entri {
  final String id;
  String tanggal; // yyyy-mm-dd
  int mood; // 1 (berat) sampai 5 (senang)
  String prompt;
  String isi;
  int diubah; // milidetik

  Entri({
    required this.id,
    required this.tanggal,
    required this.mood,
    required this.prompt,
    required this.isi,
    required this.diubah,
  });

  Map<String, dynamic> toJson() =>
      {'id': id, 'tanggal': tanggal, 'mood': mood, 'prompt': prompt, 'isi': isi, 'diubah': diubah};

  factory Entri.fromJson(Map<String, dynamic> j) => Entri(
        id: j['id'] as String,
        tanggal: j['tanggal'] as String,
        mood: (j['mood'] as num).toInt(),
        prompt: (j['prompt'] ?? '') as String,
        isi: (j['isi'] ?? '') as String,
        diubah: (j['diubah'] as num?)?.toInt() ?? 0,
      );
}

/// Jenis agenda di Kalender Akademik.
enum JenisAgenda { ujian, tugas, pelajaran, kegiatan }

extension JenisAgendaLabel on JenisAgenda {
  String get label => switch (this) {
        JenisAgenda.ujian => 'Ujian',
        JenisAgenda.tugas => 'Deadline tugas',
        JenisAgenda.pelajaran => 'Pelajaran',
        JenisAgenda.kegiatan => 'Kegiatan',
      };
  String get ikon => switch (this) {
        JenisAgenda.ujian => '📝',
        JenisAgenda.tugas => '⏰',
        JenisAgenda.pelajaran => '📚',
        JenisAgenda.kegiatan => '🎒',
      };
}

class Agenda {
  final String id;
  String tanggal;
  String judul;
  JenisAgenda jenis;

  Agenda({required this.id, required this.tanggal, required this.judul, required this.jenis});

  Map<String, dynamic> toJson() => {'id': id, 'tanggal': tanggal, 'judul': judul, 'jenis': jenis.name};

  factory Agenda.fromJson(Map<String, dynamic> j) => Agenda(
        id: j['id'] as String,
        tanggal: j['tanggal'] as String,
        judul: (j['judul'] ?? '') as String,
        jenis: JenisAgenda.values.firstWhere((e) => e.name == j['jenis'],
            orElse: () => JenisAgenda.kegiatan),
      );
}

/// Catatan Study Log setelah satu sesi belajar.
class SesiBelajar {
  final String id;
  String tanggal;
  String mapel;
  int menit;
  String catatan;

  SesiBelajar(
      {required this.id,
      required this.tanggal,
      required this.mapel,
      required this.menit,
      required this.catatan});

  Map<String, dynamic> toJson() =>
      {'id': id, 'tanggal': tanggal, 'mapel': mapel, 'menit': menit, 'catatan': catatan};

  factory SesiBelajar.fromJson(Map<String, dynamic> j) => SesiBelajar(
        id: j['id'] as String,
        tanggal: j['tanggal'] as String,
        mapel: (j['mapel'] ?? '') as String,
        menit: (j['menit'] as num?)?.toInt() ?? 0,
        catatan: (j['catatan'] ?? '') as String,
      );
}

/// Surat Masa Depan: hanya bisa dibaca mulai tanggal [buka].
class Surat {
  final String id;
  String dibuat;
  String buka;
  String judul;
  String isi;

  Surat({required this.id, required this.dibuat, required this.buka, required this.judul, required this.isi});

  bool get terbuka => buka.compareTo(kunciTanggal(DateTime.now())) <= 0;

  Map<String, dynamic> toJson() => {'id': id, 'dibuat': dibuat, 'buka': buka, 'judul': judul, 'isi': isi};

  factory Surat.fromJson(Map<String, dynamic> j) => Surat(
        id: j['id'] as String,
        dibuat: j['dibuat'] as String,
        buka: j['buka'] as String,
        judul: (j['judul'] ?? '') as String,
        isi: (j['isi'] ?? '') as String,
      );
}

/// Semua data disimpan di satu file JSON di penyimpanan pribadi aplikasi (offline).
class Gudang extends ChangeNotifier {
  Gudang._();
  static final Gudang i = Gudang._();

  final List<Entri> entri = [];
  final List<Agenda> agenda = [];
  final List<SesiBelajar> belajar = [];
  final List<Surat> surat = [];
  String? pin;
  String nama = '';
  int menitFokus = 25;

  File? _file;

  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _file = File('${dir.path}/nora.json');
    if (await _file!.exists()) {
      try {
        _muat(jsonDecode(await _file!.readAsString()) as Map<String, dynamic>);
      } catch (_) {
        // File rusak: simpan salinannya agar tidak hilang, lalu mulai kosong.
        await _file!.copy('${dir.path}/nora-rusak-${DateTime.now().millisecondsSinceEpoch}.json');
      }
    }
  }

  void _muat(Map<String, dynamic> j) {
    List<Map<String, dynamic>> daftar(String k) =>
        ((j[k] as List?) ?? []).cast<Map<String, dynamic>>();
    entri
      ..clear()
      ..addAll(daftar('entri').map(Entri.fromJson));
    agenda
      ..clear()
      ..addAll(daftar('agenda').map(Agenda.fromJson));
    belajar
      ..clear()
      ..addAll(daftar('belajar').map(SesiBelajar.fromJson));
    surat
      ..clear()
      ..addAll(daftar('surat').map(Surat.fromJson));
    pin = j['pin'] as String?;
    nama = (j['nama'] ?? '') as String;
    menitFokus = (j['menitFokus'] as num?)?.toInt() ?? 25;
  }

  Map<String, dynamic> keJson({bool denganPin = true}) => {
        'versi': 1,
        'nama': nama,
        'menitFokus': menitFokus,
        if (denganPin) 'pin': pin,
        'entri': entri.map((e) => e.toJson()).toList(),
        'agenda': agenda.map((e) => e.toJson()).toList(),
        'belajar': belajar.map((e) => e.toJson()).toList(),
        'surat': surat.map((e) => e.toJson()).toList(),
      };

  Future<void> simpan() async {
    notifyListeners();
    final f = _file;
    if (f == null) return;
    // Tulis ke file sementara dulu supaya data tidak rusak bila aplikasi tertutup di tengah jalan.
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(keJson()));
    await tmp.rename(f.path);
  }

  /// Cadangan berupa teks JSON (tanpa PIN), bisa disalin ke catatan atau dikirim ke diri sendiri.
  String cadangan() => const JsonEncoder.withIndent(' ').convert(keJson(denganPin: false));

  Future<void> pulihkan(String teks) async {
    final j = jsonDecode(teks) as Map<String, dynamic>;
    if (j['entri'] == null) throw const FormatException('Bukan cadangan Nora');
    final pinLama = pin;
    final lama = keJson();
    try {
      _muat(j);
    } catch (_) {
      _muat(lama); // isi cadangan rusak: kembalikan data semula
      rethrow;
    }
    pin = pinLama;
    await simpan();
  }

  String idBaru() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

  // ---------- Jurnal ----------

  List<Entri> entriTanggal(String t) => entri.where((e) => e.tanggal == t).toList();

  Entri? entriPertama(String t) {
    for (final e in entri) {
      if (e.tanggal == t) return e;
    }
    return null;
  }

  List<Entri> get entriTerbaru {
    final l = [...entri];
    l.sort((a, b) {
      final c = b.tanggal.compareTo(a.tanggal);
      return c != 0 ? c : b.diubah.compareTo(a.diubah);
    });
    return l;
  }

  Future<void> simpanEntri(Entri e) async {
    e.diubah = DateTime.now().millisecondsSinceEpoch;
    if (!entri.any((x) => x.id == e.id)) entri.add(e);
    await simpan();
  }

  Future<void> hapusEntri(Entri e) async {
    entri.removeWhere((x) => x.id == e.id);
    await simpan();
  }

  /// Rata-rata mood untuk satu tanggal, atau null bila belum menulis.
  double? moodTanggal(String t) {
    final l = entriTanggal(t);
    if (l.isEmpty) return null;
    return l.map((e) => e.mood).reduce((a, b) => a + b) / l.length;
  }

  /// Streak yang tidak menghukum: hitung hari menulis dalam 7 hari terakhir,
  /// plus rentetan hari berturut-turut (hari ini boleh belum diisi).
  int get rentetan {
    final hari = entri.map((e) => e.tanggal).toSet();
    var d = DateTime.now();
    if (!hari.contains(kunciTanggal(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (hari.contains(kunciTanggal(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  int get hariMenulisMingguIni {
    final hari = entri.map((e) => e.tanggal).toSet();
    final now = DateTime.now();
    var n = 0;
    for (var k = 0; k < 7; k++) {
      if (hari.contains(kunciTanggal(now.subtract(Duration(days: k))))) n++;
    }
    return n;
  }

  // ---------- Agenda ----------

  List<Agenda> agendaTanggal(String t) => agenda.where((a) => a.tanggal == t).toList();

  List<Agenda> get agendaMendatang {
    final hariIni = kunciTanggal(DateTime.now());
    final l = agenda.where((a) => a.tanggal.compareTo(hariIni) >= 0).toList();
    l.sort((a, b) => a.tanggal.compareTo(b.tanggal));
    return l;
  }

  Future<void> simpanAgenda(Agenda a) async {
    if (!agenda.any((x) => x.id == a.id)) agenda.add(a);
    await simpan();
  }

  Future<void> hapusAgenda(Agenda a) async {
    agenda.removeWhere((x) => x.id == a.id);
    await simpan();
  }

  /// Bandingkan mood di sekitar hari ujian/deadline (H-1 sampai hari H) dengan hari lain.
  ({double? sekitarUjian, double? hariLain, int jumlahUjian}) polaMoodUjian() {
    final sibuk = <String>{};
    var jumlah = 0;
    for (final a in agenda) {
      if (a.jenis != JenisAgenda.ujian && a.jenis != JenisAgenda.tugas) continue;
      jumlah++;
      final d = dariKunci(a.tanggal);
      sibuk.add(a.tanggal);
      sibuk.add(kunciTanggal(d.subtract(const Duration(days: 1))));
    }
    final a = <int>[], b = <int>[];
    for (final e in entri) {
      (sibuk.contains(e.tanggal) ? a : b).add(e.mood);
    }
    double? rata(List<int> l) => l.isEmpty ? null : l.reduce((x, y) => x + y) / l.length;
    return (sekitarUjian: rata(a), hariLain: rata(b), jumlahUjian: jumlah);
  }

  // ---------- Study Log ----------

  Future<void> simpanSesi(SesiBelajar s) async {
    if (!belajar.any((x) => x.id == s.id)) belajar.add(s);
    await simpan();
  }

  Future<void> hapusSesi(SesiBelajar s) async {
    belajar.removeWhere((x) => x.id == s.id);
    await simpan();
  }

  /// Total menit belajar per mapel, terbesar dulu.
  List<MapEntry<String, int>> rekapMapel({int hari = 30}) {
    final batas = kunciTanggal(DateTime.now().subtract(Duration(days: hari - 1)));
    final m = <String, int>{};
    for (final s in belajar) {
      if (s.tanggal.compareTo(batas) < 0) continue;
      m[s.mapel] = (m[s.mapel] ?? 0) + s.menit;
    }
    return m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  List<String> get daftarMapel {
    final s = <String>{};
    for (final b in belajar.reversed) {
      s.add(b.mapel);
    }
    return s.toList();
  }

  // ---------- Surat ----------

  Future<void> simpanSurat(Surat s) async {
    if (!surat.any((x) => x.id == s.id)) surat.add(s);
    await simpan();
  }

  Future<void> hapusSurat(Surat s) async {
    surat.removeWhere((x) => x.id == s.id);
    await simpan();
  }

  // ---------- PIN ----------

  Future<void> aturPin(String? baru) async {
    pin = baru == null ? null : sandikan(baru);
    await simpan();
  }

  bool cocokPin(String p) => pin != null && pin == sandikan(p);
}
