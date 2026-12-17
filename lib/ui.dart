import 'package:flutter/material.dart';

import 'db.dart';

void kabar(BuildContext context, String pesan) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));

Future<bool> yakin(BuildContext context, String judul, String isi, {String ya = 'Ya'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ya)),
      ],
    ),
  );
  return r ?? false;
}

/// Membatasi lebar konten supaya tetap enak dibaca di tablet dan versi web.
class Lebar extends StatelessWidget {
  final Widget child;
  const Lebar({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: child),
      );
}

class ChipStatus extends StatelessWidget {
  final String status;
  const ChipStatus(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (bg, fg) = switch (status) {
      'terbit' => (const Color(0xFFE7F4EC), const Color(0xFF1E6B3C)),
      'revisi' => (const Color(0xFFFFF6E5), const Color(0xFF8A5A00)),
      'ditolak' => (cs.errorContainer, cs.onErrorContainer),
      'review' => (cs.primaryContainer, cs.onPrimaryContainer),
      _ => (cs.surfaceContainerHighest, cs.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(statusLabel[status] ?? status,
          style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }
}

class Label extends StatelessWidget {
  final String teks;
  const Label(this.teks, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(8)),
      child: Text(teks, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: cs.onSecondaryContainer)),
    );
  }
}

String tanggal(DateTime? d) {
  if (d == null) return '-';
  const b = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return '${d.day} ${b[d.month - 1]} ${d.year}';
}

/// Tampilan baca naskah lengkap (dipakai reviewer dan pencari literatur).
class IsiNaskah extends StatelessWidget {
  final Naskah n;
  const IsiNaskah(this.n, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final b in templateBagian)
          if ((n.bagian[b.$1] ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(b.$2, style: t.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            SelectableText(n.bagian[b.$1]!, style: const TextStyle(fontSize: 15, height: 1.6)),
          ],
      ],
    );
  }
}
