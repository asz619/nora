import 'package:flutter/material.dart';

import '../db.dart';
import 'akun.dart';
import 'naskah_daftar.dart';
import 'pustaka.dart';
import 'review.dart';

/// Kerangka utama setelah masuk. Tab Review hanya muncul untuk reviewer.
class Rumah extends StatefulWidget {
  const Rumah({super.key});

  @override
  State<Rumah> createState() => _RumahState();
}

class _RumahState extends State<Rumah> {
  Profil? _profil;
  String? _galat;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final p = await Data.profilSaya();
      if (mounted) setState(() => _profil = p);
    } catch (e) {
      if (mounted) setState(() => _galat = pesanGalat(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profil;
    if (p == null) {
      return Scaffold(
        body: Center(
          child: _galat == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_galat!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                        onPressed: () {
                          setState(() => _galat = null);
                          _muat();
                        },
                        child: const Text('Coba lagi')),
                  ]),
                ),
        ),
      );
    }

    final halaman = <(String, IconData, Widget)>[
      ('Naskahku', Icons.edit_document, NaskahDaftarScreen(profil: p)),
      if (p.reviewer) ('Review', Icons.rate_review_outlined, const ReviewScreen()),
      ('Literatur', Icons.search, const PustakaScreen()),
      ('Akun', Icons.person_outline, AkunScreen(profil: p, onUbah: _muat)),
    ];
    final i = _tab.clamp(0, halaman.length - 1);

    return Scaffold(
      appBar: AppBar(title: Text(halaman[i].$1 == 'Naskahku' ? namaAplikasi : halaman[i].$1)),
      body: IndexedStack(index: i, children: [for (final h in halaman) h.$3]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (x) => setState(() => _tab = x),
        destinations: [for (final h in halaman) NavigationDestination(icon: Icon(h.$2), label: h.$1)],
      ),
    );
  }
}
