import 'package:flutter/material.dart';

import '../data.dart';
import '../util.dart';

/// Pilihan mood lima tingkat.
class PilihMood extends StatelessWidget {
  final int? nilai;
  final ValueChanged<int> onPilih;
  const PilihMood({super.key, required this.nilai, required this.onPilih});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final m in daftarMood)
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onPilih(m.nilai),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: nilai == m.nilai ? m.warna.withAlpha(90) : null,
                border: Border.all(color: nilai == m.nilai ? m.warna : cs.outlineVariant),
              ),
              child: Column(
                children: [
                  Text(m.emoji, style: TextStyle(fontSize: nilai == m.nilai ? 30 : 26)),
                  const SizedBox(height: 2),
                  Text(m.label, style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Menulis atau mengubah satu entri jurnal.
class TulisScreen extends StatefulWidget {
  final Entri? entri;
  final String? tanggal;
  final int? mood;
  const TulisScreen({super.key, this.entri, this.tanggal, this.mood});

  @override
  State<TulisScreen> createState() => _TulisScreenState();
}

class _TulisScreenState extends State<TulisScreen> {
  late final TextEditingController _isi = TextEditingController(text: widget.entri?.isi ?? '');
  late int? _mood = widget.entri?.mood ?? widget.mood;
  late final String _tanggal = widget.entri?.tanggal ?? widget.tanggal ?? kunciTanggal(DateTime.now());
  late final String _prompt = widget.entri?.prompt ?? promptUntuk(dariKunci(_tanggal));

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_mood == null) {
      kabar(context, 'Pilih mood dulu, ya.');
      return;
    }
    final e = widget.entri ??
        Entri(id: Gudang.i.idBaru(), tanggal: _tanggal, mood: _mood!, prompt: _prompt, isi: '', diubah: 0);
    e
      ..mood = _mood!
      ..isi = _isi.text.trim();
    await Gudang.i.simpanEntri(e);
    if (!mounted) return;
    if (tandaKrisis(e.isi)) await tampilkanBantuan(context);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _hapus() async {
    if (!await yakin(context, 'Hapus entri?', 'Tulisan ini akan hilang dan tidak bisa dikembalikan.')) return;
    await Gudang.i.hapusEntri(widget.entri!);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(tanggalPendek(dariKunci(_tanggal))),
        actions: [
          if (widget.entri != null) IconButton(onPressed: _hapus, icon: const Icon(Icons.delete_outline)),
          TextButton(onPressed: _simpan, child: const Text('Simpan')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Gimana perasaanmu?', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          PilihMood(nilai: _mood, onPilih: (m) => setState(() => _mood = m)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(12)),
            child: Text('💬 $_prompt', style: TextStyle(color: cs.onSecondaryContainer)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _isi,
            autofocus: widget.entri == null,
            minLines: 8,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Tulis sebebasnya. Satu-dua kalimat juga cukup.',
            ),
          ),
          const SizedBox(height: 8),
          Text('Hanya tersimpan di HP ini. Tidak ada yang bisa membacanya selain kamu.',
              style: TextStyle(fontSize: 12, color: cs.outline)),
        ],
      ),
    );
  }
}
