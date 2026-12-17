import 'package:flutter/material.dart';

import '../db.dart';
import '../ui.dart';

class AkunScreen extends StatefulWidget {
  final Profil profil;
  final VoidCallback onUbah;
  const AkunScreen({super.key, required this.profil, required this.onUbah});

  @override
  State<AkunScreen> createState() => _AkunScreenState();
}

class _AkunScreenState extends State<AkunScreen> {
  late final _nama = TextEditingController(text: widget.profil.nama);
  late final _instansi = TextEditingController(text: widget.profil.instansi);
  late String _kategori = widget.profil.kategori;
  bool _sibuk = false;

  @override
  void dispose() {
    _nama.dispose();
    _instansi.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    setState(() => _sibuk = true);
    try {
      await Data.ubahProfil(nama: _nama.text.trim(), kategori: _kategori, instansi: _instansi.text.trim());
      if (mounted) kabar(context, 'Profil tersimpan.');
      widget.onUbah();
    } catch (e) {
      if (mounted) kabar(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final peran = switch (widget.profil.peran) {
      'admin' => 'Admin',
      'reviewer' => 'Reviewer',
      _ => 'Penulis',
    };
    return Lebar(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Text(widget.profil.nama.isEmpty ? '?' : widget.profil.nama[0].toUpperCase())),
            title: Text(db.auth.currentUser?.email ?? ''),
            subtitle: Text('Peran: $peran'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama lengkap (tampil saat artikel terbit)'),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final k in kategoriLabel.entries)
              ChoiceChip(
                label: Text(k.value),
                selected: _kategori == k.key,
                onSelected: (_) => setState(() => _kategori = k.key),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _instansi, decoration: const InputDecoration(labelText: 'Sekolah / kampus / instansi')),
          const SizedBox(height: 16),
          FilledButton(onPressed: _sibuk ? null : _simpan, child: const Text('Simpan profil')),
          const Divider(height: 40),
          if (widget.profil.peran == 'penulis')
            Text('Dosen atau guru yang ingin menjadi reviewer dapat menghubungi admin.',
                style: TextStyle(fontSize: 12, color: cs.outline)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              if (await yakin(context, 'Keluar?', 'Anda perlu masuk lagi untuk menulis atau mereview.', ya: 'Keluar')) {
                await db.auth.signOut();
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
