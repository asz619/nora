import 'package:flutter/material.dart';

import '../db.dart';
import '../ui.dart';
import 'pustaka.dart';

class MasukScreen extends StatefulWidget {
  const MasukScreen({super.key});

  @override
  State<MasukScreen> createState() => _MasukScreenState();
}

class _MasukScreenState extends State<MasukScreen> {
  bool _daftar = false;
  bool _sibuk = false;
  String _kategori = 'mahasiswa';
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  final _nama = TextEditingController();
  final _instansi = TextEditingController();

  @override
  void dispose() {
    for (final c in [_email, _sandi, _nama, _instansi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _kirim() async {
    final email = _email.text.trim();
    final sandi = _sandi.text;
    if (!email.contains('@') || sandi.length < 6) {
      kabar(context, 'Isi email yang benar dan kata sandi minimal 6 karakter.');
      return;
    }
    if (_daftar && _nama.text.trim().isEmpty) {
      kabar(context, 'Isi nama lengkap.');
      return;
    }
    setState(() => _sibuk = true);
    try {
      if (_daftar) {
        final r = await db.auth.signUp(email: email, password: sandi, data: {
          'nama': _nama.text.trim(),
          'kategori': _kategori,
          'instansi': _instansi.text.trim(),
        });
        if (r.session == null && mounted) {
          await showDialog<void>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Cek email Anda'),
              content: Text('Kami mengirim tautan konfirmasi ke $email. Buka tautan itu, lalu masuk.'),
              actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
            ),
          );
          setState(() => _daftar = false);
        }
      } else {
        await db.auth.signInWithPassword(email: email, password: sandi);
      }
    } catch (e) {
      if (mounted) kabar(context, pesanGalat(e));
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _lupa() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      kabar(context, 'Isi email Anda dulu.');
      return;
    }
    try {
      await db.auth.resetPasswordForEmail(email);
      if (mounted) kabar(context, 'Tautan atur ulang kata sandi dikirim ke $email.');
    } catch (e) {
      if (mounted) kabar(context, pesanGalat(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Lebar(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 24),
              Text('Jurnal ilmiah terbuka', style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold)),
              Text(namaAplikasi, style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('Tulis, cek keaslian, review, dan terbitkan karya ilmiah. '
                  'Untuk siswa SMA, mahasiswa, dan umum.'),
              const SizedBox(height: 28),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Masuk')),
                  ButtonSegment(value: true, label: Text('Daftar')),
                ],
                selected: {_daftar},
                onSelectionChanged: (s) => setState(() => _daftar = s.first),
              ),
              const SizedBox(height: 16),
              if (_daftar) ...[
                TextField(
                  controller: _nama,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama lengkap (tampil saat artikel terbit)'),
                ),
                const SizedBox(height: 12),
                const Text('Saya menulis sebagai'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final k in kategoriLabel.entries)
                      ChoiceChip(
                        label: Text(k.value),
                        selected: _kategori == k.key,
                        onSelected: (_) => setState(() => _kategori = k.key),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _instansi,
                  decoration: InputDecoration(
                    labelText: switch (_kategori) {
                      'sma' => 'Nama sekolah',
                      'mahasiswa' => 'Kampus dan prodi',
                      _ => 'Instansi (opsional)',
                    },
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _sandi,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(labelText: 'Kata sandi'),
                onSubmitted: (_) => _kirim(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _sibuk ? null : _kirim,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                child: Text(_sibuk ? 'Tunggu...' : (_daftar ? 'Buat akun' : 'Masuk')),
              ),
              if (!_daftar) TextButton(onPressed: _lupa, child: const Text('Lupa kata sandi?')),
              const Divider(height: 40),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(appBar: AppBar(title: const Text('Cari literatur')), body: const PustakaScreen()),
                  ),
                ),
                icon: const Icon(Icons.search),
                label: const Text('Cari literatur tanpa masuk'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
