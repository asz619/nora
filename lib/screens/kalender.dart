import 'package:flutter/material.dart';

import '../data.dart';
import '../util.dart';
import 'tulis.dart';

/// Kalender Akademik: jadwal, deadline, dan ujian ditampilkan berdampingan dengan mood.
class KalenderScreen extends StatefulWidget {
  const KalenderScreen({super.key});

  @override
  State<KalenderScreen> createState() => _KalenderScreenState();
}

class _KalenderScreenState extends State<KalenderScreen> {
  DateTime _bulan = DateTime(DateTime.now().year, DateTime.now().month);
  String _pilih = kunciTanggal(DateTime.now());

  void _geser(int n) => setState(() => _bulan = DateTime(_bulan.year, _bulan.month + n));

  Future<void> _tambahAgenda([Agenda? lama]) async {
    final hasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FormAgenda(tanggal: _pilih, lama: lama),
    );
    if (hasil == true && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Gudang.i,
      builder: (context, _) {
        final g = Gudang.i;
        final cs = Theme.of(context).colorScheme;
        final hariIni = kunciTanggal(DateTime.now());
        final awal = DateTime(_bulan.year, _bulan.month, 1);
        final jumlahHari = DateTime(_bulan.year, _bulan.month + 1, 0).day;
        final kosongDepan = awal.weekday - 1; // Senin sebagai hari pertama
        final agendaPilih = g.agendaTanggal(_pilih);
        final entriPilih = g.entriTanggal(_pilih);
        final pola = g.polaMoodUjian();

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _tambahAgenda,
            icon: const Icon(Icons.add),
            label: const Text('Agenda'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
              children: [
                Row(
                  children: [
                    IconButton(onPressed: () => _geser(-1), icon: const Icon(Icons.chevron_left)),
                    Expanded(
                      child: Text('${namaBulan[_bulan.month - 1]} ${_bulan.year}',
                          textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                    ),
                    IconButton(onPressed: () => _geser(1), icon: const Icon(Icons.chevron_right)),
                  ],
                ),
                Row(
                  children: [
                    for (final h in namaHari)
                      Expanded(
                        child: Center(
                          child: Text(h.substring(0, 3),
                              style: TextStyle(fontSize: 12, color: cs.outline, fontWeight: FontWeight.bold)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 0.8,
                  children: [
                    for (var k = 0; k < kosongDepan; k++) const SizedBox(),
                    for (var d = 1; d <= jumlahHari; d++)
                      _SelHari(
                        tanggal: DateTime(_bulan.year, _bulan.month, d),
                        dipilih: _pilih == kunciTanggal(DateTime(_bulan.year, _bulan.month, d)),
                        hariIni: hariIni == kunciTanggal(DateTime(_bulan.year, _bulan.month, d)),
                        onTap: () => setState(() => _pilih = kunciTanggal(DateTime(_bulan.year, _bulan.month, d))),
                      ),
                  ],
                ),
                const Divider(height: 24),
                Text(tanggalPanjang(dariKunci(_pilih)), style: Theme.of(context).textTheme.titleMedium),
                if (agendaPilih.isEmpty && entriPilih.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Belum ada agenda atau tulisan.', style: TextStyle(color: cs.outline)),
                  ),
                for (final a in agendaPilih)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(a.jenis.ikon, style: const TextStyle(fontSize: 24)),
                    title: Text(a.judul),
                    subtitle: Text(a.jenis.label),
                    onTap: () => _tambahAgenda(a),
                  ),
                for (final e in entriPilih)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(moodDari(e.mood).emoji, style: const TextStyle(fontSize: 24)),
                    title: Text(e.isi.isEmpty ? 'Mood: ${moodDari(e.mood).label}' : e.isi,
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => TulisScreen(entri: e))),
                  ),
                if (_pilih.compareTo(hariIni) <= 0)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => TulisScreen(tanggal: _pilih))),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Tulis jurnal untuk hari ini'),
                    ),
                  ),
                const SizedBox(height: 12),
                _KartuPola(pola: pola),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SelHari extends StatelessWidget {
  final DateTime tanggal;
  final bool dipilih;
  final bool hariIni;
  final VoidCallback onTap;
  const _SelHari({required this.tanggal, required this.dipilih, required this.hariIni, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final g = Gudang.i;
    final k = kunciTanggal(tanggal);
    final mood = g.moodTanggal(k);
    final agenda = g.agendaTanggal(k);
    final cs = Theme.of(context).colorScheme;
    final adaUjian = agenda.any((a) => a.jenis == JenisAgenda.ujian);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: mood != null ? moodDari(mood).warna.withAlpha(60) : null,
          border: Border.all(
            color: dipilih ? cs.primary : (hariIni ? cs.primary.withAlpha(120) : Colors.transparent),
            width: dipilih ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${tanggal.day}',
                style: TextStyle(fontWeight: hariIni ? FontWeight.bold : null, color: adaUjian ? cs.error : null)),
            SizedBox(
              height: 18,
              child: mood != null
                  ? Text(moodDari(mood).emoji, style: const TextStyle(fontSize: 13))
                  : null,
            ),
            SizedBox(
              height: 6,
              child: agenda.isEmpty
                  ? null
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final _ in agenda.take(3))
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuPola extends StatelessWidget {
  final ({double? sekitarUjian, double? hariLain, int jumlahUjian}) pola;
  const _KartuPola({required this.pola});

  @override
  Widget build(BuildContext context) {
    final a = pola.sekitarUjian, b = pola.hariLain;
    String isi;
    if (pola.jumlahUjian == 0) {
      isi = 'Tambahkan jadwal ujian dan deadline. Nora akan membandingkan mood-mu di sekitar hari itu dengan hari biasa.';
    } else if (a == null || b == null) {
      isi = 'Isi jurnal di sekitar hari ujian dan di hari biasa supaya polanya terlihat.';
    } else {
      final selisih = a - b;
      final arah = selisih.abs() < 0.3
          ? 'hampir sama dengan'
          : selisih < 0
              ? 'lebih rendah dari'
              : 'lebih tinggi dari';
      isi = 'Mood-mu menjelang ujian/deadline (${moodDari(a).emoji} ${a.toStringAsFixed(1)}) '
          '$arah hari biasa (${moodDari(b).emoji} ${b.toStringAsFixed(1)}).';
      if (selisih <= -0.3) isi += ' Coba cicil belajar lebih awal dan sisihkan waktu istirahat.';
    }
    return Card(
      child: ListTile(
        leading: const Text('🔎', style: TextStyle(fontSize: 24)),
        title: const Text('Pola mood & jadwal'),
        subtitle: Text(isi),
      ),
    );
  }
}

class _FormAgenda extends StatefulWidget {
  final String tanggal;
  final Agenda? lama;
  const _FormAgenda({required this.tanggal, this.lama});

  @override
  State<_FormAgenda> createState() => _FormAgendaState();
}

class _FormAgendaState extends State<_FormAgenda> {
  late final TextEditingController _judul = TextEditingController(text: widget.lama?.judul ?? '');
  late JenisAgenda _jenis = widget.lama?.jenis ?? JenisAgenda.ujian;
  late DateTime _tanggal = dariKunci(widget.lama?.tanggal ?? widget.tanggal);

  @override
  void dispose() {
    _judul.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final judul = _judul.text.trim();
    if (judul.isEmpty) return;
    final a = widget.lama ??
        Agenda(id: Gudang.i.idBaru(), tanggal: '', judul: '', jenis: _jenis);
    a
      ..judul = judul
      ..jenis = _jenis
      ..tanggal = kunciTanggal(_tanggal);
    await Gudang.i.simpanAgenda(a);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.lama == null ? 'Agenda baru' : 'Ubah agenda', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final j in JenisAgenda.values)
                ChoiceChip(
                  label: Text('${j.ikon} ${j.label}'),
                  selected: _jenis == j,
                  onSelected: (_) => setState(() => _jenis = j),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _judul,
            autofocus: widget.lama == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Judul', hintText: 'mis. UTS Matematika, Tugas esai'),
            onSubmitted: (_) => _simpan(),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(tanggalPanjang(_tanggal)),
            trailing: const Text('Ganti'),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _tanggal,
                firstDate: DateTime(2020),
                lastDate: DateTime(2040),
              );
              if (d != null) setState(() => _tanggal = d);
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.lama != null)
                TextButton(
                  onPressed: () async {
                    await Gudang.i.hapusAgenda(widget.lama!);
                    if (context.mounted) Navigator.pop(context, true);
                  },
                  child: const Text('Hapus'),
                ),
              const Spacer(),
              FilledButton(onPressed: _simpan, child: const Text('Simpan')),
            ],
          ),
        ],
      ),
    );
  }
}
