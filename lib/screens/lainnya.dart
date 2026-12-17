import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data.dart';
import '../util.dart';
import 'kunci.dart';
import 'surat.dart';

class LainnyaScreen extends StatelessWidget {
  const LainnyaScreen({super.key});

  Future<void> _ubahNama(BuildContext context) async {
    final c = TextEditingController(text: Gudang.i.nama);
    final nama = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Nama panggilan'),
        content: TextField(
          controller: c,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'mis. Nara'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
    if (nama != null) {
      Gudang.i.nama = nama;
      await Gudang.i.simpan();
    }
  }

  Future<void> _salinCadangan(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: Gudang.i.cadangan()));
    if (context.mounted) {
      kabar(context, 'Cadangan disalin. Tempel ke catatan pribadi atau kirim ke dirimu sendiri.');
    }
  }

  Future<void> _pulihkan(BuildContext context) async {
    final c = TextEditingController();
    final teks = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Pulihkan dari cadangan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Tempel teks cadangan Nora. Data di HP ini akan diganti dengan isi cadangan.'),
            const SizedBox(height: 12),
            TextField(controller: c, maxLines: 5, decoration: const InputDecoration(hintText: '{ "versi": 1, ... }')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final data = await Clipboard.getData(Clipboard.kTextPlain);
              c.text = data?.text ?? '';
            },
            child: const Text('Tempel'),
          ),
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Pulihkan')),
        ],
      ),
    );
    if (teks == null || teks.trim().isEmpty || !context.mounted) return;
    try {
      await Gudang.i.pulihkan(teks);
      if (context.mounted) kabar(context, 'Data berhasil dipulihkan.');
    } catch (_) {
      if (context.mounted) kabar(context, 'Teks itu bukan cadangan Nora yang valid.');
    }
  }

  Future<void> _aturPin(BuildContext context) async {
    final g = Gudang.i;
    if (g.pin == null) {
      final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const BuatPinScreen()));
      if (ok == true && context.mounted) kabar(context, 'PIN aktif. Nora akan terkunci saat dibuka.');
      return;
    }
    final pilihan = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
                leading: const Icon(Icons.password),
                title: const Text('Ganti PIN'),
                onTap: () => Navigator.pop(c, 'ganti')),
            ListTile(
                leading: const Icon(Icons.lock_open),
                title: const Text('Matikan PIN'),
                onTap: () => Navigator.pop(c, 'matikan')),
          ],
        ),
      ),
    );
    if (pilihan == null || !context.mounted) return;
    // Minta PIN lama sebelum mengubah apa pun.
    final benar = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (c) => Scaffold(
          appBar: AppBar(),
          body: Center(
            child: SingleChildScrollView(
              child: PapanPin(
                judul: 'Masukkan PIN lama',
                onSelesai: (p) async {
                  if (!g.cocokPin(p)) return 'PIN salah.';
                  Navigator.pop(c, true);
                  return null;
                },
              ),
            ),
          ),
        ),
      ),
    );
    if (benar != true || !context.mounted) return;
    if (pilihan == 'matikan') {
      await g.aturPin(null);
      if (context.mounted) kabar(context, 'PIN dimatikan.');
    } else {
      await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const BuatPinScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Gudang.i,
      builder: (context, _) {
        final g = Gudang.i;
        final cs = Theme.of(context).colorScheme;
        final suratTerbuka = g.surat.where((s) => s.terbuka).length;
        return SafeArea(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: cs.primary,
                      child: Text('N',
                          style: TextStyle(fontSize: 26, color: cs.onPrimary, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nora', style: Theme.of(context).textTheme.titleLarge),
                        Text('by Jogja Humaniora · Ruang cerita pelajar Indonesia',
                            style: TextStyle(fontSize: 12, color: cs.outline)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _Angka(nilai: g.entri.length, label: 'tulisan'),
                    _Angka(nilai: g.belajar.fold<int>(0, (a, s) => a + s.menit) ~/ 60, label: 'jam belajar'),
                    _Angka(nilai: g.surat.length, label: 'surat'),
                  ],
                ),
              ),
              const Divider(height: 24),
              ListTile(
                leading: const Icon(Icons.mail_outline),
                title: const Text('Surat Masa Depan'),
                subtitle: Text(suratTerbuka > 0 ? '$suratTerbuka surat sudah bisa dibuka 💌' : 'Pesan untuk dirimu nanti'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SuratScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.badge_outlined),
                title: const Text('Nama panggilan'),
                subtitle: Text(g.nama.isEmpty ? 'Belum diisi' : g.nama),
                onTap: () => _ubahNama(context),
              ),
              ListTile(
                leading: Icon(g.pin == null ? Icons.lock_open : Icons.lock),
                title: const Text('Kunci PIN'),
                subtitle: Text(g.pin == null ? 'Mati' : 'Aktif'),
                onTap: () => _aturPin(context),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.copy_all_outlined),
                title: const Text('Salin cadangan'),
                subtitle: const Text('Semua tulisan sebagai teks, untuk disimpan sendiri'),
                onTap: () => _salinCadangan(context),
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('Pulihkan dari cadangan'),
                onTap: () => _pulihkan(context),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.favorite_border),
                title: const Text('Butuh teman bicara?'),
                subtitle: const Text('Info layanan bantuan kesehatan jiwa'),
                onTap: () => tampilkanBantuan(context),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privasi'),
                subtitle: const Text(
                    'Versi ini sepenuhnya offline. Tulisanmu hanya tersimpan di HP ini, tidak dikirim ke server mana pun.'),
              ),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Versi 0.1 (MVP)', textAlign: TextAlign.center),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Angka extends StatelessWidget {
  final int nilai;
  final String label;
  const _Angka({required this.nilai, required this.label});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text('$nilai', style: Theme.of(context).textTheme.headlineSmall),
            Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.outline)),
          ],
        ),
      );
}
