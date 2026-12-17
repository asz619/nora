import 'package:flutter/material.dart';

import '../data.dart';
import '../util.dart';
import 'tulis.dart';

class HariIniScreen extends StatelessWidget {
  const HariIniScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Gudang.i,
      builder: (context, _) {
        final g = Gudang.i;
        final sekarang = DateTime.now();
        final hariIni = kunciTanggal(sekarang);
        final entriHariIni = g.entriTanggal(hariIni);
        final agenda = g.agendaMendatang.take(3).toList();
        final riwayat = g.entriTerbaru.where((e) => e.tanggal != hariIni).take(20).toList();
        final cs = Theme.of(context).colorScheme;
        final jam = sekarang.hour;
        final sapa = jam < 11
            ? 'Selamat pagi'
            : jam < 15
                ? 'Selamat siang'
                : jam < 18
                    ? 'Selamat sore'
                    : 'Selamat malam';

        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text(tanggalPanjang(sekarang), style: TextStyle(color: cs.outline)),
              Text('$sapa${g.nama.isEmpty ? '' : ', ${g.nama}'} 👋',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              _KartuRentetan(rentetan: g.rentetan, minggu: g.hariMenulisMingguIni),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Jurnal 1 Menit', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text('💬 ${promptUntuk(sekarang)}'),
                      const SizedBox(height: 14),
                      if (entriHariIni.isEmpty) ...[
                        PilihMood(
                          nilai: null,
                          onPilih: (m) => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => TulisScreen(mood: m))),
                        ),
                        const SizedBox(height: 6),
                        Text('Ketuk mood untuk mulai menulis.',
                            style: TextStyle(fontSize: 12, color: cs.outline)),
                      ] else ...[
                        for (final e in entriHariIni) _BarisEntri(e: e, tampilTanggal: false),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => Navigator.push(
                                context, MaterialPageRoute(builder: (_) => const TulisScreen())),
                            icon: const Icon(Icons.add),
                            label: const Text('Tulis lagi'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (agenda.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Agenda terdekat', style: Theme.of(context).textTheme.titleMedium),
                for (final a in agenda)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(a.jenis.ikon, style: const TextStyle(fontSize: 24)),
                    title: Text(a.judul),
                    subtitle: Text('${a.jenis.label} · ${tanggalPendek(dariKunci(a.tanggal))}'),
                    trailing: Text(hariLagi(a.tanggal), style: TextStyle(color: cs.primary)),
                  ),
              ],
              if (riwayat.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Tulisan sebelumnya', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                for (final e in riwayat) _BarisEntri(e: e),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _KartuRentetan extends StatelessWidget {
  final int rentetan;
  final int minggu;
  const _KartuRentetan({required this.rentetan, required this.minggu});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Tidak ada hukuman bila bolong: yang ditonjolkan jumlah hari menulis minggu ini.
    final pesan = minggu == 0
        ? 'Mulai lagi kapan saja. Satu kalimat pun sudah berarti.'
        : rentetan >= 2
            ? '$rentetan hari berturut-turut. Keren!'
            : 'Setiap tulisan dihitung, tidak harus setiap hari.';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Text('🌱', style: TextStyle(fontSize: 30, color: cs.onPrimaryContainer)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$minggu dari 7 hari menulis minggu ini',
                    style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                Text(pesan, style: TextStyle(color: cs.onPrimaryContainer)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisEntri extends StatelessWidget {
  final Entri e;
  final bool tampilTanggal;
  const _BarisEntri({required this.e, this.tampilTanggal = true});

  @override
  Widget build(BuildContext context) {
    final m = moodDari(e.mood);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(backgroundColor: m.warna.withAlpha(70), child: Text(m.emoji)),
      title: Text(e.isi.isEmpty ? '(hanya mood: ${m.label})' : e.isi,
          maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: tampilTanggal ? Text(tanggalPendek(dariKunci(e.tanggal))) : null,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TulisScreen(entri: e))),
    );
  }
}
