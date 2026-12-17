import 'package:flutter/material.dart';

import '../db.dart';
import '../ui.dart';
import 'naskah_edit.dart';

class NaskahDaftarScreen extends StatefulWidget {
  final Profil profil;
  const NaskahDaftarScreen({super.key, required this.profil});

  @override
  State<NaskahDaftarScreen> createState() => _NaskahDaftarScreenState();
}

class _NaskahDaftarScreenState extends State<NaskahDaftarScreen> {
  List<Naskah>? _daftar;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final l = await Data.naskahSaya();
      if (mounted) setState(() {
        _daftar = l;
        _galat = null;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  Future<void> _buka(Naskah n) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => NaskahEditScreen(id: n.id)));
    _muat();
  }

  Future<void> _baru() async {
    final judul = TextEditingController();
    var bidang = daftarBidang.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setD) => AlertDialog(
          title: const Text('Naskah baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: judul,
                autofocus: true,
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Judul'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: bidang,
                decoration: const InputDecoration(labelText: 'Bidang'),
                items: [for (final b in daftarBidang) DropdownMenuItem(value: b, child: Text(b))],
                onChanged: (v) => setD(() => bidang = v ?? bidang),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Buat')),
          ],
        ),
      ),
    );
    if (ok != true || judul.text.trim().isEmpty) return;
    try {
      final n = await Data.buatNaskah(judul: judul.text.trim(), bidang: bidang, jenjang: widget.profil.kategori);
      if (mounted) await _buka(n);
    } catch (e) {
      if (mounted) kabar(context, pesanGalat(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final daftar = _daftar;
    final syarat = syaratKategori[widget.profil.kategori] ?? syaratKategori['umum']!;
    // Syarat dinilai dari naskah yang paling maju.
    Naskah? utama;
    const urutan = ['ditolak', 'draf', 'revisi', 'review', 'terbit'];
    for (final n in daftar ?? <Naskah>[]) {
      if (utama == null || urutan.indexOf(n.status) > urutan.indexOf(utama.status)) utama = n;
    }

    bool? terpenuhi(String kode) {
      final n = utama;
      return switch (kode) {
        'lengkap' => n != null && n.lengkap,
        'cek' => n != null && (n.status == 'review' || n.status == 'terbit' || n.lolosCek),
        'terbit' => n != null && n.status == 'terbit',
        _ => null, // dicatat di luar aplikasi
      };
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _baru,
        icon: const Icon(Icons.add),
        label: const Text('Naskah baru'),
      ),
      body: RefreshIndicator(
        onRefresh: _muat,
        child: Lebar(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Text('Halo, ${widget.profil.nama.isEmpty ? 'Penulis' : widget.profil.nama}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              Text(kategoriLabel[widget.profil.kategori] ?? '', style: TextStyle(color: cs.outline)),
              const SizedBox(height: 16),
              if (_galat != null)
                Card(child: ListTile(title: Text(_galat!), trailing: TextButton(onPressed: _muat, child: const Text('Ulangi')))),
              if (daftar == null && _galat == null) const Center(child: CircularProgressIndicator()),
              if (daftar != null && daftar.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Belum ada naskah. Ketuk "Naskah baru" untuk mulai menulis dengan template IMRaD.',
                        style: TextStyle(color: cs.onSurfaceVariant)),
                  ),
                ),
              for (final n in daftar ?? <Naskah>[])
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _buka(n),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(n.judul.isEmpty ? '(tanpa judul)' : n.judul,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.35)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                            ChipStatus(n.status),
                            Text('${n.jumlahKata} kata · ${n.bidang}', style: TextStyle(fontSize: 12, color: cs.outline)),
                          ]),
                          if (n.status == 'revisi' && (n.catatanReviewer ?? '').isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text('Catatan reviewer: ${n.catatanReviewer}', maxLines: 3, overflow: TextOverflow.ellipsis),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(syarat.$1, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Card(
                child: Column(
                  children: [
                    for (final s in syarat.$3)
                      ListTile(
                        dense: true,
                        leading: switch (terpenuhi(s.$2)) {
                          true => const Icon(Icons.check_circle, color: Color(0xFF3C9A62)),
                          false => Icon(Icons.radio_button_unchecked, color: cs.outline),
                          null => Icon(Icons.assignment_ind_outlined, color: cs.outline),
                        },
                        title: Text(s.$1),
                        subtitle: terpenuhi(s.$2) == null ? const Text('Dicatat oleh pembimbing/sekolah/prodi') : null,
                      ),
                  ],
                ),
              ),
              Text(syarat.$2, style: TextStyle(fontSize: 12, color: cs.outline)),
            ],
          ),
        ),
      ),
    );
  }
}
