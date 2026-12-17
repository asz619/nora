import 'package:flutter/material.dart';

import '../db.dart';
import '../ui.dart';

/// Hasil cek keaslian, pernyataan keaslian, lalu kirim ke reviewer.
/// Mengembalikan true bila naskah terkirim.
class CekScreen extends StatefulWidget {
  final String naskahId;
  const CekScreen({super.key, required this.naskahId});

  @override
  State<CekScreen> createState() => _CekScreenState();
}

class _CekScreenState extends State<CekScreen> {
  Map<String, dynamic>? _hasil;
  String? _galat;
  bool _pernyataan = false;
  bool _mengirim = false;

  @override
  void initState() {
    super.initState();
    _jalankan();
  }

  Future<void> _jalankan() async {
    setState(() {
      _hasil = null;
      _galat = null;
    });
    try {
      final h = await Data.cekKemiripan(widget.naskahId);
      if (mounted) setState(() => _hasil = h);
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  Future<void> _kirim() async {
    setState(() => _mengirim = true);
    try {
      await Data.kirim(widget.naskahId);
      if (!mounted) return;
      kabar(context, 'Terkirim ke reviewer secara anonim.');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) kabar(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = _hasil;
    return Scaffold(
      appBar: AppBar(title: const Text('Cek keaslian')),
      body: Lebar(
        child: h == null
            ? Center(
                child: _galat == null
                    ? const Column(mainAxisSize: MainAxisSize.min, children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text('Membandingkan dengan naskah lain...'),
                      ])
                    : Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(_galat!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          FilledButton(onPressed: _jalankan, child: const Text('Coba lagi')),
                        ]),
                      ),
              )
            : _isi(context, cs, h),
      ),
    );
  }

  Widget _isi(BuildContext context, ColorScheme cs, Map<String, dynamic> h) {
    final persen = (h['persen'] as num?)?.toDouble() ?? 0;
    final lolos = persen < batasKemiripan;
    final warna = lolos ? const Color(0xFF1E6B3C) : cs.error;
    final temuan = ((h['temuan'] as List?) ?? []).cast<Map>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: warna, width: 8)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('${persen.toStringAsFixed(persen % 1 == 0 ? 0 : 1)}%',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: warna)),
                    Text('kemiripan', style: TextStyle(fontSize: 10, color: cs.outline)),
                  ]),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(lolos ? 'Lolos. Siap dikirim.' : 'Belum lolos',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: warna)),
                    const SizedBox(height: 4),
                    Text('Batas: di bawah $batasKemiripan%. Paragraf kutipan (diawali tanda petik) dan daftar pustaka tidak dihitung.',
                        style: const TextStyle(fontSize: 12, height: 1.4)),
                  ]),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (temuan.isEmpty)
          const Card(child: ListTile(leading: Icon(Icons.check_circle_outline), title: Text('Tidak ada paragraf yang mirip dengan naskah lain.')))
        else ...[
          Text('Paragraf yang mirip', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          for (final t in temuan)
            Card(
              child: ListTile(
                title: Text('"${t['kutipan']}..."', style: const TextStyle(fontSize: 13)),
                subtitle: Text('Bagian ${t['bagian']} · mirip ${t['skor']}% dengan "${t['sumber']}"'),
              ),
            ),
          Text('Parafrasekan dengan kata-katamu sendiri atau jadikan kutipan langsung bersumber, lalu cek ulang.',
              style: TextStyle(fontSize: 12, color: cs.outline)),
        ],
        const SizedBox(height: 8),
        Card(
          color: cs.surfaceContainerHighest,
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'Cek ini membandingkan naskahmu dengan semua naskah di aplikasi. '
              'Pemeriksaan ke sumber internet dilakukan reviewer dengan Turnitin.',
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (lolos) ...[
          CheckboxListTile(
            value: _pernyataan,
            onChanged: (v) => setState(() => _pernyataan = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              'Saya menyatakan naskah ini karya saya sendiri, semua sumber sudah dikutip, dan data tidak dimanipulasi.',
              style: TextStyle(fontSize: 13),
            ),
          ),
          FilledButton(
            onPressed: _pernyataan && !_mengirim ? _kirim : null,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: Text(_mengirim ? 'Mengirim...' : 'Kirim ke reviewer'),
          ),
        ] else
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            child: const Text('Kembali ke naskah'),
          ),
      ],
    );
  }
}
