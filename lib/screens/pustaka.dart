import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db.dart';
import '../ui.dart';

/// Pencarian artikel yang sudah terbit. Bisa dipakai tanpa login.
class PustakaScreen extends StatefulWidget {
  const PustakaScreen({super.key});

  @override
  State<PustakaScreen> createState() => _PustakaScreenState();
}

class _PustakaScreenState extends State<PustakaScreen> {
  final _cari = TextEditingController();
  String? _bidang;
  String? _jenjang;
  List<Naskah>? _hasil;
  String? _galat;
  Timer? _tunda;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _cari.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final l = await Data.cariLiteratur(kata: _cari.text, bidang: _bidang, jenjang: _jenjang);
      if (mounted) setState(() {
        _hasil = l;
        _galat = null;
      });
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  void _ketik(String _) {
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 400), _muat);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = _hasil;
    return RefreshIndicator(
      onRefresh: _muat,
      child: Lebar(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _cari,
              onChanged: _ketik,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Judul, kata kunci, atau nama penulis',
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final j in [null, ...kategoriLabel.keys])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(j == null ? 'Semua jenjang' : kategoriLabel[j]!),
                      selected: _jenjang == j,
                      onSelected: (_) {
                        setState(() => _jenjang = j);
                        _muat();
                      },
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final b in [null, ...daftarBidang])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(b ?? 'Semua bidang'),
                      selected: _bidang == b,
                      onSelected: (_) {
                        setState(() => _bidang = b);
                        _muat();
                      },
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            if (_galat != null) Card(child: ListTile(title: Text(_galat!))),
            if (h == null && _galat == null) const Center(child: CircularProgressIndicator()),
            if (h != null)
              Text('${h.length} artikel · semua sudah lolos cek keaslian dan review',
                  style: TextStyle(fontSize: 12, color: cs.outline)),
            for (final n in h ?? <Naskah>[])
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BacaArtikelScreen(naskah: n))),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.judul, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.35)),
                        const SizedBox(height: 4),
                        Text('${n.penulisNama ?? '-'} · $namaJurnal · ${n.terbitPada?.year ?? ''}',
                            style: TextStyle(fontSize: 12, color: cs.outline)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 6, children: [Label(n.bidang), Label(kategoriLabel[n.jenjang] ?? n.jenjang)]),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BacaArtikelScreen extends StatelessWidget {
  final Naskah naskah;
  const BacaArtikelScreen({super.key, required this.naskah});

  @override
  Widget build(BuildContext context) {
    final n = naskah;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Salin sitasi',
            icon: const Icon(Icons.format_quote),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: n.sitasi));
              if (context.mounted) kabar(context, 'Sitasi APA disalin.');
            },
          ),
        ],
      ),
      body: Lebar(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(spacing: 6, children: [Label(n.bidang), Label(kategoriLabel[n.jenjang] ?? n.jenjang)]),
            const SizedBox(height: 10),
            SelectableText(n.judul, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(n.penulisNama ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('$namaJurnal · terbit ${tanggal(n.terbitPada)}', style: TextStyle(color: cs.outline)),
            if (n.kataKunci.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Kata kunci: ${n.kataKunci}', style: const TextStyle(fontStyle: FontStyle.italic)),
            ],
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                title: const Text('Sitasi (APA)'),
                subtitle: SelectableText(n.sitasi),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip: 'Salin',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: n.sitasi));
                    if (context.mounted) kabar(context, 'Sitasi disalin.');
                  },
                ),
              ),
            ),
            IsiNaskah(n),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
