import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../util.dart';

/// Study Log: timer Pomodoro, catatan setelah belajar, dan rekap per mapel untuk persiapan ujian.
class BelajarScreen extends StatefulWidget {
  const BelajarScreen({super.key});

  @override
  State<BelajarScreen> createState() => _BelajarScreenState();
}

enum _Fase { siap, fokus, istirahat }

class _BelajarScreenState extends State<BelajarScreen> {
  _Fase _fase = _Fase.siap;
  DateTime? _selesai; // waktu akhir fase berjalan; dihitung dari jam agar tetap tepat setelah HP dikunci
  Duration _sisa = Duration.zero;
  bool _jeda = false;
  Timer? _timer;
  int _menitDipakai = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _mulai(_Fase fase, int menit) {
    _timer?.cancel();
    setState(() {
      _fase = fase;
      _jeda = false;
      _sisa = Duration(minutes: menit);
      _selesai = DateTime.now().add(_sisa);
      if (fase == _Fase.fokus) _menitDipakai = menit;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _detak());
  }

  void _detak() {
    final s = _selesai;
    if (s == null || _jeda) return;
    final sisa = s.difference(DateTime.now());
    if (sisa <= Duration.zero) {
      _timer?.cancel();
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
      final dariFokus = _fase == _Fase.fokus;
      setState(() {
        _fase = _Fase.siap;
        _selesai = null;
        _sisa = Duration.zero;
      });
      if (dariFokus) _catat(menit: _menitDipakai, setelahFokus: true);
      return;
    }
    setState(() => _sisa = sisa);
  }

  void _jedaAtauLanjut() {
    setState(() {
      if (_jeda) {
        _selesai = DateTime.now().add(_sisa);
        _jeda = false;
      } else {
        _jeda = true;
      }
    });
  }

  void _berhenti() {
    _timer?.cancel();
    final terpakai = _fase == _Fase.fokus ? _menitDipakai - _sisa.inMinutes : 0;
    setState(() {
      _fase = _Fase.siap;
      _selesai = null;
      _jeda = false;
    });
    if (terpakai >= 5) _catat(menit: terpakai, setelahFokus: true);
  }

  Future<void> _catat({int? menit, bool setelahFokus = false, SesiBelajar? lama}) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FormSesi(menit: menit ?? 25, lama: lama),
    );
    if (ok == true && setelahFokus && mounted) {
      final mulaiIstirahat = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Mantap! 🎉'),
          content: const Text('Istirahat 5 menit dulu? Minum, regangkan badan, jauhkan layar.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Nanti')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Istirahat')),
          ],
        ),
      );
      if (mulaiIstirahat == true) _mulai(_Fase.istirahat, 5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Gudang.i,
      builder: (context, _) {
        final g = Gudang.i;
        final rekap = g.rekapMapel();
        final totalMenit = rekap.fold<int>(0, (a, e) => a + e.value);
        final riwayat = [...g.belajar]..sort((a, b) => b.tanggal.compareTo(a.tanggal));
        final mm = _sisa.inMinutes.toString().padLeft(2, '0');
        final dd = (_sisa.inSeconds % 60).toString().padLeft(2, '0');
        final berjalan = _fase != _Fase.siap;

        return Scaffold(
          floatingActionButton: berjalan
              ? null
              : FloatingActionButton.small(
                  tooltip: 'Catat sesi manual',
                  onPressed: () => _catat(),
                  child: const Icon(Icons.note_add_outlined),
                ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                Text('Study Log', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                Card(
                  color: _fase == _Fase.istirahat ? cs.tertiaryContainer : cs.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          switch (_fase) {
                            _Fase.siap => 'Siap fokus?',
                            _Fase.fokus => _jeda ? 'Dijeda' : 'Fokus belajar',
                            _Fase.istirahat => 'Istirahat dulu',
                          },
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          berjalan ? '$mm:$dd' : '${g.menitFokus}:00',
                          style: Theme.of(context)
                              .textTheme
                              .displayLarge
                              ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                        const SizedBox(height: 8),
                        if (!berjalan) ...[
                          SegmentedButton<int>(
                            segments: const [
                              ButtonSegment(value: 15, label: Text('15')),
                              ButtonSegment(value: 25, label: Text('25')),
                              ButtonSegment(value: 45, label: Text('45')),
                            ],
                            selected: {g.menitFokus},
                            emptySelectionAllowed: true,
                            onSelectionChanged: (s) {
                              if (s.isEmpty) return;
                              g.menitFokus = s.first;
                              g.simpan();
                            },
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => _mulai(_Fase.fokus, g.menitFokus),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Mulai Pomodoro'),
                          ),
                        ] else
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_fase == _Fase.fokus)
                                FilledButton.tonalIcon(
                                  onPressed: _jedaAtauLanjut,
                                  icon: Icon(_jeda ? Icons.play_arrow : Icons.pause),
                                  label: Text(_jeda ? 'Lanjut' : 'Jeda'),
                                ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: _berhenti,
                                icon: const Icon(Icons.stop),
                                label: const Text('Selesai'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Rekap 30 hari · ${totalMenit ~/ 60} jam ${totalMenit % 60} menit',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                if (rekap.isEmpty)
                  Text('Belum ada sesi. Selesaikan satu Pomodoro, lalu tulis apa yang kamu pelajari.',
                      style: TextStyle(color: cs.outline)),
                for (final r in rekap)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.key),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: LinearProgressIndicator(
                        value: totalMenit == 0 ? 0 : r.value / rekap.first.value,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    trailing: Text('${r.value} mnt'),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => _RekapMapelScreen(mapel: r.key))),
                  ),
                if (riwayat.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Catatan belajar', style: Theme.of(context).textTheme.titleMedium),
                  for (final s in riwayat.take(30))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(child: Text('${s.menit}')),
                      title: Text(s.mapel),
                      subtitle: Text(
                          '${tanggalPendek(dariKunci(s.tanggal))}${s.catatan.isEmpty ? '' : ' · ${s.catatan}'}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      onTap: () => _catat(lama: s),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Semua catatan satu mapel, untuk dibaca ulang sebelum ujian.
class _RekapMapelScreen extends StatelessWidget {
  final String mapel;
  const _RekapMapelScreen({required this.mapel});

  @override
  Widget build(BuildContext context) {
    final l = Gudang.i.belajar.where((s) => s.mapel == mapel).toList()
      ..sort((a, b) => a.tanggal.compareTo(b.tanggal));
    final total = l.fold<int>(0, (a, s) => a + s.menit);
    return Scaffold(
      appBar: AppBar(title: Text('Rekap $mapel')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${l.length} sesi · $total menit. Baca ulang catatanmu sebelum ujian.'),
          const SizedBox(height: 12),
          for (final s in l)
            Card(
              child: ListTile(
                title: Text(tanggalPanjang(dariKunci(s.tanggal))),
                subtitle: Text(s.catatan.isEmpty ? '(tanpa catatan)' : s.catatan),
                trailing: Text('${s.menit} mnt'),
              ),
            ),
        ],
      ),
    );
  }
}

class _FormSesi extends StatefulWidget {
  final int menit;
  final SesiBelajar? lama;
  const _FormSesi({required this.menit, this.lama});

  @override
  State<_FormSesi> createState() => _FormSesiState();
}

class _FormSesiState extends State<_FormSesi> {
  late final _mapel = TextEditingController(text: widget.lama?.mapel ?? '');
  late final _catatan = TextEditingController(text: widget.lama?.catatan ?? '');
  late int _menit = widget.lama?.menit ?? widget.menit;

  @override
  void dispose() {
    _mapel.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final mapel = _mapel.text.trim();
    if (mapel.isEmpty) {
      kabar(context, 'Isi nama mapel atau mata kuliah.');
      return;
    }
    final s = widget.lama ??
        SesiBelajar(
            id: Gudang.i.idBaru(), tanggal: kunciTanggal(DateTime.now()), mapel: '', menit: 0, catatan: '');
    s
      ..mapel = mapel
      ..menit = _menit
      ..catatan = _catatan.text.trim();
    await Gudang.i.simpanSesi(s);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final saran = Gudang.i.daftarMapel.take(6).toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.lama == null ? 'Apa yang barusan kamu pelajari?' : 'Ubah catatan',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextField(
              controller: _mapel,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Mapel / mata kuliah'),
            ),
            if (saran.isNotEmpty)
              Wrap(
                spacing: 6,
                children: [
                  for (final m in saran)
                    ActionChip(label: Text(m), onPressed: () => setState(() => _mapel.text = m)),
                ],
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _catatan,
              minLines: 3,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan singkat',
                hintText: 'Rumus, konsep, atau bagian yang masih bingung',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Durasi'),
                Expanded(
                  child: Slider(
                    value: _menit.clamp(5, 180).toDouble(),
                    min: 5,
                    max: 180,
                    divisions: 35,
                    label: '$_menit menit',
                    onChanged: (v) => setState(() => _menit = v.round()),
                  ),
                ),
                Text('$_menit mnt'),
              ],
            ),
            Row(
              children: [
                if (widget.lama != null)
                  TextButton(
                    onPressed: () async {
                      await Gudang.i.hapusSesi(widget.lama!);
                      if (context.mounted) Navigator.pop(context, false);
                    },
                    child: const Text('Hapus'),
                  ),
                const Spacer(),
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Lewati')),
                FilledButton(onPressed: _simpan, child: const Text('Simpan')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
