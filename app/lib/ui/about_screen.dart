import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import 'theme.dart';

final _contentVersionProvider = FutureProvider<String>((ref) => ref.watch(contentRepoProvider).contentVersion());

const _sources = [
  (
    'KANJIDIC2 dan KRADFILE',
    'Electronic Dictionary Research and Development Group (EDRDG), lisensi CC BY-SA 4.0. '
        'Sumber arti Inggris, bacaan, jumlah coretan, frekuensi, dan komponen kanji.',
  ),
  (
    'Daftar level JLPT',
    'Jonathan Waller (tanos.co.uk), lisensi CC BY. Diambil lewat kanji-data oleh David Luz Gouveia (MIT) '
        'dan open-anki-jlpt-decks oleh Jam Sinclair (MIT).',
  ),
  (
    'Huruf',
    'Noto Serif JP, Klee One, dan Literata, lisensi SIL Open Font License 1.1. Teks lisensinya ada di bawah.',
  ),
  (
    'Arti bahasa Indonesia',
    'Diterjemahkan khusus untuk aplikasi ini. Arti bertanda "belum dicek" sebaiknya dibandingkan dengan arti Inggris.',
  ),
];

const _licenses = {
  'Noto Serif JP': 'assets/licenses/OFL-NotoSerifJP.txt',
  'Klee One': 'assets/licenses/OFL-KleeOne.txt',
  'Literata': 'assets/licenses/OFL-Literata.txt',
};

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.kc;
    final version = ref.watch(_contentVersionProvider).value ?? '-';
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text('Aplikasi pribadi untuk belajar 979 kanji N5 sampai N2. Semua data ada di HP, tanpa internet.',
              style: TextStyle(fontSize: 15, color: c.ink)),
          const SizedBox(height: 8),
          Text('Versi konten $version', style: TextStyle(fontSize: 13, color: c.muted)),
          const SizedBox(height: 24),
          for (final (title, body) in _sources) ...[
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink)),
            const SizedBox(height: 4),
            Text(body, style: TextStyle(fontSize: 14, color: c.muted, height: 1.4)),
            const SizedBox(height: 16),
          ],
          for (final e in _licenses.entries)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Lisensi ${e.key}', style: TextStyle(fontSize: 15, color: c.ink)),
              children: [
                FutureBuilder<String>(
                  future: rootBundle.loadString(e.value),
                  builder: (context, snap) => Text(
                    snap.data ?? (snap.hasError ? 'Teks lisensi tidak ditemukan.' : ''),
                    style: TextStyle(fontSize: 12, color: c.muted),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
