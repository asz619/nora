import 'dart:async';

import 'package:flutter/material.dart';

import '../db.dart';
import '../ui.dart';
import 'cek.dart';

/// Editor naskah dengan template IMRaD dan simpan otomatis.
/// Setiap simpan mencatat versi per bagian; tempelan teks besar ditandai sebagai bukti keaslian.
class NaskahEditScreen extends StatefulWidget {
  final String id;
  const NaskahEditScreen({super.key, required this.id});

  @override
  State<NaskahEditScreen> createState() => _NaskahEditScreenState();
}

class _NaskahEditScreenState extends State<NaskahEditScreen> {
  Naskah? _n;
  Map<String, dynamic> _stat = {};
  String? _galat;
  final _judul = TextEditingController();
  final _kunci = TextEditingController();
  final Map<String, TextEditingController> _bagian = {};
  final Map<String, String> _tersimpan = {}; // isi terakhir yang sudah tersimpan per bagian
  final Map<String, int> _panjangSebelum = {};
  final Set<String> _tempelan = {};
  Timer? _tunda;
  bool _kotor = false;
  bool _menyimpan = false;
  DateTime? _terakhirSimpan;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    if (_kotor) _simpan(); // simpan sisa perubahan saat keluar
    _judul.dispose();
    _kunci.dispose();
    for (final c in _bagian.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final n = await Data.naskah(widget.id);
      final s = await Data.statistik(widget.id).catchError((_) => <String, dynamic>{});
      if (!mounted) return;
      _judul.text = n.judul;
      _kunci.text = n.kataKunci;
      for (final b in templateBagian) {
        final isi = n.bagian[b.$1] ?? '';
        (_bagian[b.$1] ??= TextEditingController()).text = isi;
        _tersimpan[b.$1] = isi;
        _panjangSebelum[b.$1] = isi.length;
      }
      setState(() {
        _n = n;
        _stat = s;
        _galat = null;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  void _berubah(String? kunci) {
    if (kunci != null) {
      final c = _bagian[kunci]!;
      final sebelum = _panjangSebelum[kunci] ?? 0;
      // Lonjakan lebih dari 300 karakter dalam satu perubahan = teks ditempel.
      if (c.text.length - sebelum > 300) _tempelan.add(kunci);
      _panjangSebelum[kunci] = c.text.length;
    }
    _kotor = true;
    _tunda?.cancel();
    _tunda = Timer(const Duration(seconds: 3), _simpan);
    if (mounted) setState(() {});
  }

  Future<void> _simpan() async {
    final n = _n;
    if (n == null || !n.bisaDiubah || _menyimpan || !_kotor) return;
    _menyimpan = true;
    _kotor = false;
    final versi = <Map<String, dynamic>>[];
    for (final b in templateBagian) {
      final isi = _bagian[b.$1]!.text;
      final lama = _tersimpan[b.$1] ?? '';
      if (isi != lama) {
        versi.add({
          'naskah_id': n.id,
          'bagian': b.$1,
          'isi': isi,
          'panjang': isi.length,
          'selisih': isi.length - lama.length,
          'tempelan': _tempelan.contains(b.$1),
        });
      }
      n.bagian[b.$1] = isi;
    }
    n.judul = _judul.text.trim();
    n.kataKunci = _kunci.text.trim();
    try {
      await Data.simpanNaskah(n, versi);
      for (final v in versi) {
        _tersimpan[v['bagian'] as String] = v['isi'] as String;
      }
      _tempelan.clear();
      _terakhirSimpan = DateTime.now();
    } catch (e) {
      _kotor = true;
      if (mounted) kabar(context, 'Gagal menyimpan: ${pesanGalat(e)}');
    } finally {
      _menyimpan = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _cek() async {
    _tunda?.cancel();
    await _simpan();
    if (!mounted || _n == null) return;
    final n = _n!;
    if (!n.lengkap) {
      final lanjut = await yakin(context, 'Naskah belum lengkap',
          'Setiap bagian minimal 30 kata dan daftar pustaka harus diisi sebelum dikirim. Tetap cek keaslian sekarang?',
          ya: 'Tetap cek');
      if (!lanjut || !mounted) return;
    }
    final terkirim = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => CekScreen(naskahId: n.id)));
    if (terkirim == true && mounted) {
      Navigator.pop(context);
    } else {
      _muat();
    }
  }

  Future<void> _hapus() async {
    if (!await yakin(context, 'Hapus naskah?', 'Naskah dan seluruh riwayatnya akan dihapus permanen.', ya: 'Hapus')) {
      return;
    }
    try {
      _kotor = false;
      await Data.hapusNaskah(widget.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) kabar(context, pesanGalat(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _n;
    final cs = Theme.of(context).colorScheme;
    if (n == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: _galat == null ? const CircularProgressIndicator() : Text(_galat!)),
      );
    }
    final ubah = n.bisaDiubah;
    final kata = templateBagian.fold<int>(
        0, (a, b) => b.$1 == 'pustaka' ? a : a + hitungKata(_bagian[b.$1]?.text ?? ''));
    final simpanTeks = _menyimpan
        ? 'Menyimpan...'
        : _kotor
            ? 'Belum tersimpan'
            : _terakhirSimpan != null
                ? 'Tersimpan'
                : '';

    return Scaffold(
      appBar: AppBar(
        title: Text('$kata kata', style: const TextStyle(fontSize: 16)),
        actions: [
          if (simpanTeks.isNotEmpty)
            Center(child: Padding(padding: const EdgeInsets.only(right: 8), child: Text(simpanTeks, style: TextStyle(fontSize: 12, color: cs.outline)))),
          if (n.status == 'draf')
            PopupMenuButton<String>(
              onSelected: (_) => _hapus(),
              itemBuilder: (_) => const [PopupMenuItem(value: 'hapus', child: Text('Hapus naskah'))],
            ),
        ],
      ),
      bottomNavigationBar: ubah
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton.icon(
                  onPressed: _cek,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(n.status == 'revisi' ? 'Cek keaslian & kirim revisi' : 'Cek keaslian & kirim'),
                ),
              ),
            )
          : null,
      body: Lebar(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(spacing: 8, runSpacing: 6, children: [
              ChipStatus(n.status),
              Label(n.bidang),
              Label(kategoriLabel[n.jenjang] ?? n.jenjang),
              if (n.putaran > 1) Label('Putaran ${n.putaran}'),
            ]),
            if (n.status == 'revisi' || n.status == 'ditolak')
              Card(
                color: const Color(0xFFFFF6E5),
                margin: const EdgeInsets.only(top: 12),
                child: ListTile(
                  title: const Text('Catatan reviewer (anonim)', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF8A5A00))),
                  subtitle: Text(n.catatanReviewer ?? '-', style: const TextStyle(color: Color(0xFF3D2C00))),
                ),
              ),
            if (n.status == 'review')
              const Card(
                margin: EdgeInsets.only(top: 12),
                child: ListTile(
                  leading: Icon(Icons.hourglass_top),
                  title: Text('Sedang direview'),
                  subtitle: Text('Naskah dikunci sampai reviewer memberi keputusan.'),
                ),
              ),
            if (n.status == 'terbit')
              Card(
                color: const Color(0xFFE7F4EC),
                margin: const EdgeInsets.only(top: 12),
                child: ListTile(
                  leading: const Icon(Icons.verified, color: Color(0xFF1E6B3C)),
                  title: const Text('Diterima dan terbit', style: TextStyle(color: Color(0xFF1E6B3C), fontWeight: FontWeight.bold)),
                  subtitle: Text('$namaJurnal · ${tanggal(n.terbitPada)}\nSitasi: ${n.sitasi}', style: const TextStyle(color: Color(0xFF2C4A38))),
                ),
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _judul,
              enabled: ubah,
              maxLines: null,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.35),
              decoration: const InputDecoration(labelText: 'Judul', border: InputBorder.none),
              onChanged: (_) => _berubah(null),
            ),
            TextField(
              controller: _kunci,
              enabled: ubah,
              decoration: const InputDecoration(labelText: 'Kata kunci (pisahkan dengan koma)', isDense: true),
              onChanged: (_) => _berubah(null),
            ),
            for (final b in templateBagian) ...[
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: Text(b.$2, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                Text('${hitungKata(_bagian[b.$1]?.text ?? '')} kata', style: TextStyle(fontSize: 12, color: cs.outline)),
              ]),
              const SizedBox(height: 6),
              TextField(
                controller: _bagian[b.$1],
                enabled: ubah,
                minLines: b.$1 == 'abstrak' || b.$1 == 'kesimpulan' ? 4 : 6,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(hintText: b.$3, alignLabelWithHint: true),
                onChanged: (_) => _berubah(b.$1),
              ),
            ],
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Bukti keaslian tulisan', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('Direkam otomatis setiap kali naskah tersimpan. Reviewer bisa melihat ringkasan ini.',
                        style: TextStyle(fontSize: 12, color: cs.outline)),
                    const SizedBox(height: 10),
                    Wrap(spacing: 24, runSpacing: 8, children: [
                      _Angka('${_stat['sesi'] ?? 0}', 'sesi menulis'),
                      _Angka('${_stat['hari'] ?? 0}', 'hari menulis'),
                      _Angka('${_stat['versi'] ?? 0}', 'versi tersimpan'),
                      _Angka('${_stat['tempelan'] ?? 0}', 'tempelan besar'),
                    ]),
                    const SizedBox(height: 8),
                    Text('Tips: tulis langsung di sini, bukan menempel dari tempat lain. Kutipan langsung diawali tanda petik.',
                        style: TextStyle(fontSize: 12, color: cs.outline)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Angka extends StatelessWidget {
  final String nilai;
  final String label;
  const _Angka(this.nilai, this.label);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nilai, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline)),
        ],
      );
}
