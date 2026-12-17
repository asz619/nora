import 'package:flutter/material.dart';

import '../data.dart';
import '../util.dart';

/// Surat Masa Depan: ditulis sekarang, baru bisa dibaca pada tanggal yang dipilih.
class SuratScreen extends StatelessWidget {
  const SuratScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Gudang.i,
      builder: (context, _) {
        final l = [...Gudang.i.surat]..sort((a, b) => a.buka.compareTo(b.buka));
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(title: const Text('Surat Masa Depan')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const _TulisSurat())),
            icon: const Icon(Icons.mail_outline),
            label: const Text('Tulis surat'),
          ),
          body: l.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Tulis surat untuk dirimu saat lulus, wisuda, atau setahun lagi.\n'
                      'Surat terkunci sampai tanggalnya tiba. ✉️',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  children: [
                    for (final s in l)
                      Card(
                        color: s.terbuka ? cs.tertiaryContainer : null,
                        child: ListTile(
                          leading: Text(s.terbuka ? '💌' : '🔒', style: const TextStyle(fontSize: 26)),
                          title: Text(s.judul.isEmpty ? 'Surat untukku' : s.judul),
                          subtitle: Text(s.terbuka
                              ? 'Sudah bisa dibuka · ditulis ${tanggalPendek(dariKunci(s.dibuat))}'
                              : 'Terbuka ${tanggalPendek(dariKunci(s.buka))} (${hariLagi(s.buka)})'),
                          onTap: () {
                            if (!s.terbuka) {
                              kabar(context, 'Sabar ya, surat ini baru bisa dibuka ${hariLagi(s.buka)}.');
                              return;
                            }
                            Navigator.push(context, MaterialPageRoute(builder: (_) => _BacaSurat(surat: s)));
                          },
                          onLongPress: () async {
                            if (await yakin(context, 'Hapus surat?', 'Surat ini akan hilang selamanya.')) {
                              await Gudang.i.hapusSurat(s);
                            }
                          },
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _BacaSurat extends StatelessWidget {
  final Surat surat;
  const _BacaSurat({required this.surat});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(surat.judul.isEmpty ? 'Surat untukku' : surat.judul)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Ditulis ${tanggalPanjang(dariKunci(surat.dibuat))}',
              style: TextStyle(color: Theme.of(context).colorScheme.outline)),
          const SizedBox(height: 16),
          Text(surat.isi, style: const TextStyle(fontSize: 17, height: 1.5)),
        ],
      ),
    );
  }
}

class _TulisSurat extends StatefulWidget {
  const _TulisSurat();

  @override
  State<_TulisSurat> createState() => _TulisSuratState();
}

class _TulisSuratState extends State<_TulisSurat> {
  final _judul = TextEditingController();
  final _isi = TextEditingController();
  DateTime _buka = DateTime.now().add(const Duration(days: 365));

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_isi.text.trim().isEmpty) {
      kabar(context, 'Suratnya masih kosong.');
      return;
    }
    await Gudang.i.simpanSurat(Surat(
      id: Gudang.i.idBaru(),
      dibuat: kunciTanggal(DateTime.now()),
      buka: kunciTanggal(_buka),
      judul: _judul.text.trim(),
      isi: _isi.text.trim(),
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final sekarang = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Surat baru'),
        actions: [TextButton(onPressed: _simpan, child: const Text('Kunci & simpan'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _judul,
            decoration: const InputDecoration(labelText: 'Judul (opsional)', hintText: 'Untuk aku yang sudah lulus'),
          ),
          const SizedBox(height: 12),
          Text('Buka pada:', style: Theme.of(context).textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              for (final p in const [(30, '1 bulan'), (180, '6 bulan'), (365, '1 tahun'), (1095, '3 tahun')])
                ChoiceChip(
                  label: Text(p.$2),
                  selected: kunciTanggal(_buka) == kunciTanggal(sekarang.add(Duration(days: p.$1))),
                  onSelected: (_) => setState(() => _buka = sekarang.add(Duration(days: p.$1))),
                ),
              ActionChip(
                avatar: const Icon(Icons.event, size: 18),
                label: Text(tanggalPendek(_buka)),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _buka,
                    firstDate: sekarang.add(const Duration(days: 1)),
                    lastDate: DateTime(sekarang.year + 10),
                    helpText: 'Misalnya tanggal wisuda atau pengumuman kelulusan',
                  );
                  if (d != null) setState(() => _buka = d);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _isi,
            minLines: 10,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Hai, aku di masa depan. Saat menulis ini, aku sedang...',
            ),
          ),
          const SizedBox(height: 8),
          Text('Setelah disimpan, surat tidak bisa dibaca atau diubah sampai tanggalnya tiba.',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.outline)),
        ],
      ),
    );
  }
}
