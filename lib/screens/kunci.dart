import 'package:flutter/material.dart';

import '../data.dart';

/// Papan angka PIN 4 digit, dipakai untuk membuka kunci dan membuat PIN baru.
class PapanPin extends StatefulWidget {
  final String judul;
  final String? keterangan;
  final Future<String?> Function(String pin) onSelesai; // kembalikan pesan galat, atau null bila berhasil

  const PapanPin({super.key, required this.judul, this.keterangan, required this.onSelesai});

  @override
  State<PapanPin> createState() => _PapanPinState();
}

class _PapanPinState extends State<PapanPin> {
  String _isi = '';
  String? _galat;

  Future<void> _ketik(String d) async {
    if (_isi.length >= 4) return;
    setState(() {
      _isi += d;
      _galat = null;
    });
    if (_isi.length == 4) {
      final g = await widget.onSelesai(_isi);
      if (!mounted) return;
      setState(() {
        _galat = g;
        _isi = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget tombol(String label, {VoidCallback? onTap, IconData? ikon}) => Padding(
          padding: const EdgeInsets.all(8),
          child: SizedBox(
            width: 72,
            height: 72,
            child: label.isEmpty && ikon == null
                ? null
                : FilledButton.tonal(
                    style: FilledButton.styleFrom(shape: const CircleBorder(), padding: EdgeInsets.zero),
                    onPressed: onTap ?? () => _ketik(label),
                    child: ikon != null ? Icon(ikon) : Text(label, style: const TextStyle(fontSize: 26)),
                  ),
          ),
        );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(widget.judul, style: Theme.of(context).textTheme.titleLarge),
        if (widget.keterangan != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(widget.keterangan!, textAlign: TextAlign.center),
          ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            4,
            (k) => Container(
              margin: const EdgeInsets.all(8),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: k < _isi.length ? cs.primary : null,
                border: Border.all(color: cs.primary, width: 2),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 32,
          child: _galat == null
              ? null
              : Center(child: Text(_galat!, style: TextStyle(color: cs.error))),
        ),
        for (final baris in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final d in baris) tombol(d)]),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            tombol(''),
            tombol('0'),
            tombol('hapus',
                ikon: Icons.backspace_outlined,
                onTap: () => setState(() {
                      if (_isi.isNotEmpty) _isi = _isi.substring(0, _isi.length - 1);
                    })),
          ],
        ),
      ],
    );
  }
}

class LayarKunci extends StatelessWidget {
  final VoidCallback onBuka;
  const LayarKunci({super.key, required this.onBuka});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: PapanPin(
              judul: 'Nora terkunci 🔒',
              keterangan: 'Masukkan PIN untuk membuka jurnalmu.',
              onSelesai: (p) async {
                if (Gudang.i.cocokPin(p)) {
                  onBuka();
                  return null;
                }
                return 'PIN salah, coba lagi.';
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Membuat PIN baru: ketik dua kali. Mengembalikan true bila PIN tersimpan.
class BuatPinScreen extends StatefulWidget {
  const BuatPinScreen({super.key});

  @override
  State<BuatPinScreen> createState() => _BuatPinScreenState();
}

class _BuatPinScreenState extends State<BuatPinScreen> {
  String? _pertama;
  String? _pesan;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Atur PIN')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: PapanPin(
              key: ValueKey(_pertama == null),
              judul: _pertama == null ? 'Buat PIN 4 angka' : 'Ketik ulang PIN',
              keterangan: _pertama == null
                  ? (_pesan ?? 'Kalau lupa PIN, data tidak bisa dibuka.\nSimpan cadangan secara berkala.')
                  : null,
              onSelesai: (p) async {
                if (_pertama == null) {
                  setState(() {
                    _pertama = p;
                    _pesan = null;
                  });
                  return null;
                }
                if (p != _pertama) {
                  setState(() {
                    _pertama = null;
                    _pesan = 'PIN tidak sama. Ulangi dari awal.';
                  });
                  return null;
                }
                await Gudang.i.aturPin(p);
                if (context.mounted) Navigator.pop(context, true);
                return null;
              },
            ),
          ),
        ),
      ),
    );
  }
}
