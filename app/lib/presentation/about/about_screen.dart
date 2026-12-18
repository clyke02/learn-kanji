import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../domain/repositories/content_repository.dart';

const _sources = [
  (
    'KANJIDIC2 dan KRADFILE',
    'Electronic Dictionary Research and Development Group (EDRDG), lisensi CC BY-SA 4.0. '
        'Sumber arti Inggris, bacaan, jumlah coretan, frekuensi, dan komponen kanji.',
  ),
  (
    'JMdict',
    'Electronic Dictionary Research and Development Group (EDRDG), lisensi CC BY-SA 4.0. '
        'Sumber kata dan arti Inggris untuk kata di luar daftar JLPT.',
  ),
  (
    'KanjiVG',
    'Ulrich Apel dan kontributor KanjiVG, lisensi CC BY-SA 3.0. '
        'Sumber bentuk, urutan, dan arah goresan untuk latihan menulis.',
  ),
  (
    'Tanaka Corpus dan Tatoeba',
    'Tatoeba dan kontributornya, lisensi CC BY 2.0 FR. Sumber kalimat contoh dan terjemahannya.',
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

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  final _version = Get.find<ContentRepository>().contentVersion();

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Text('Aplikasi pribadi untuk belajar 2.211 kanji N5 sampai N1. Semua data ada di HP, tanpa internet.',
              style: TextStyle(fontSize: 15, color: c.ink)),
          const SizedBox(height: 8),
          FutureBuilder<String>(
            future: _version,
            builder: (context, snap) => Text('Versi konten ${snap.data ?? '-'}', style: context.captionStyle),
          ),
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
