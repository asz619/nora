import 'package:flutter/material.dart';

import '../db.dart';
import '../ui.dart';

/// Antrean review untuk dosen/guru. Identitas penulis tidak ditampilkan (blind review).
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<Naskah>? _daftar;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final l = await Data.antreanReview();
      if (mounted) setState(() {
        _daftar = l;
        _galat = null;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = _daftar;
    return RefreshIndicator(
      onRefresh: _muat,
      child: Lebar(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Naskah menunggu review', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            Text('Tarik ke bawah untuk memperbarui.', style: TextStyle(color: cs.outline)),
            const SizedBox(height: 12),
            if (_galat != null) Card(child: ListTile(title: Text(_galat!))),
            if (d == null && _galat == null) const Center(child: CircularProgressIndicator()),
            if (d != null && d.isEmpty)
              const Card(child: ListTile(title: Text('Belum ada naskah baru.'))),
            for (final n in d ?? <Naskah>[])
              Card(
                child: ListTile(
                  isThreeLine: true,
                  title: Text(n.judul, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                      '${n.bidang} · ${kategoriLabel[n.jenjang]} · putaran ${n.putaran}\n'
                      'Kemiripan ${n.kemiripan?.toStringAsFixed(0) ?? '-'}% · ${n.jumlahKata} kata'
                      '${n.reviewerId == null ? ' · belum diambil' : ''}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => FormReviewScreen(naskah: n)));
                    _muat();
                  },
                ),
              ),
            const SizedBox(height: 8),
            Card(
              color: cs.surfaceContainerHighest,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Identitas penulis disembunyikan. Periksa juga naskah dengan Turnitin kampus/sekolah '
                  'dan masukkan hasilnya di form review.',
                  style: TextStyle(fontSize: 12, height: 1.4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FormReviewScreen extends StatefulWidget {
  final Naskah naskah;
  const FormReviewScreen({super.key, required this.naskah});

  @override
  State<FormReviewScreen> createState() => _FormReviewScreenState();
}

class _FormReviewScreenState extends State<FormReviewScreen> {
  static const _rubrik = ['Orisinalitas & kebaruan', 'Ketepatan metode', 'Kekuatan pembahasan', 'Bahasa & sitasi'];
  static const _keputusan = {
    'terima': 'Terima',
    'minor': 'Revisi minor',
    'mayor': 'Revisi mayor',
    'tolak': 'Tolak',
  };

  final Map<String, int> _skor = {};
  final _catatan = TextEditingController();
  final _turnitin = TextEditingController();
  String? _putusan;
  Map<String, dynamic> _stat = {};
  bool _siap = false;
  bool _mengirim = false;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _siapkan();
  }

  @override
  void dispose() {
    _catatan.dispose();
    _turnitin.dispose();
    super.dispose();
  }

  Future<void> _siapkan() async {
    try {
      if (widget.naskah.reviewerId != uid) await Data.ambil(widget.naskah.id);
      final s = await Data.statistik(widget.naskah.id).catchError((_) => <String, dynamic>{});
      if (mounted) setState(() {
        _stat = s;
        _siap = true;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  Future<void> _kirim() async {
    final p = _putusan;
    if (p == null) return;
    if (_skor.length < _rubrik.length) {
      kabar(context, 'Isi semua nilai penilaian.');
      return;
    }
    if (p != 'terima' && _catatan.text.trim().length < 20) {
      kabar(context, 'Tulis catatan perbaikan untuk penulis (minimal 20 karakter).');
      return;
    }
    if (!await yakin(context, 'Kirim keputusan?', 'Keputusan: ${_keputusan[p]}. Keputusan tidak bisa diubah.', ya: 'Kirim')) {
      return;
    }
    setState(() => _mengirim = true);
    try {
      await Data.putuskan(
        id: widget.naskah.id,
        skor: _skor,
        catatan: _catatan.text.trim(),
        keputusan: p,
        turnitin: double.tryParse(_turnitin.text.replaceAll(',', '.').replaceAll('%', '').trim()),
      );
      if (!mounted) return;
      kabar(context, 'Keputusan terkirim.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) kabar(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.naskah;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Review naskah')),
      body: _galat != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_galat!, textAlign: TextAlign.center)))
          : !_siap
              ? const Center(child: CircularProgressIndicator())
              : Lebar(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Wrap(spacing: 8, runSpacing: 6, children: [
                        Label(n.bidang),
                        Label(kategoriLabel[n.jenjang] ?? n.jenjang),
                        Label('Putaran ${n.putaran}'),
                      ]),
                      const SizedBox(height: 10),
                      Text(n.judul, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                      if (n.kataKunci.isNotEmpty) Text('Kata kunci: ${n.kataKunci}', style: TextStyle(color: cs.outline)),
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Wrap(spacing: 20, runSpacing: 8, children: [
                            Text('Kemiripan internal: ${n.kemiripan?.toStringAsFixed(1) ?? '-'}%'),
                            Text('Sesi menulis: ${_stat['sesi'] ?? 0}'),
                            Text('Hari menulis: ${_stat['hari'] ?? 0}'),
                            Text('Versi: ${_stat['versi'] ?? 0}'),
                            Text('Tempelan besar: ${_stat['tempelan'] ?? 0}'),
                          ]),
                        ),
                      ),
                      if (n.putaran > 1 && (n.catatanReviewer ?? '').isNotEmpty)
                        Card(
                          child: ListTile(title: const Text('Catatan Anda di putaran sebelumnya'), subtitle: Text(n.catatanReviewer!)),
                        ),
                      IsiNaskah(n),
                      const Divider(height: 40),
                      Text('Penilaian (1–5)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      for (final r in _rubrik) ...[
                        const SizedBox(height: 10),
                        Text(r),
                        const SizedBox(height: 4),
                        SegmentedButton<int>(
                          segments: [for (var k = 1; k <= 5; k++) ButtonSegment(value: k, label: Text('$k'))],
                          selected: _skor[r] == null ? <int>{} : {_skor[r]!},
                          emptySelectionAllowed: true,
                          showSelectedIcon: false,
                          onSelectionChanged: (s) => setState(() {
                            if (s.isNotEmpty) _skor[r] = s.first;
                          }),
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: _turnitin,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Hasil Turnitin (%) — opsional'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _catatan,
                        minLines: 4,
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(labelText: 'Catatan untuk penulis', alignLabelWithHint: true),
                      ),
                      const SizedBox(height: 16),
                      Text('Keputusan', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final k in _keputusan.entries)
                          ChoiceChip(
                            label: Text(k.value),
                            selected: _putusan == k.key,
                            onSelected: (_) => setState(() => _putusan = k.key),
                          ),
                      ]),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _putusan != null && !_mengirim ? _kirim : null,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        child: Text(_mengirim ? 'Mengirim...' : 'Kirim keputusan'),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }
}
