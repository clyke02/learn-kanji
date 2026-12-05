import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/backup.dart';
import '../domain/models.dart';
import '../providers.dart';
import 'about_screen.dart';
import 'theme.dart';
import 'widgets/state_views.dart';

const _brakeOptions = [0, 100, 150, 200, 300, 500];

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _save(WidgetRef ref, Settings s) async {
    await ref.read(userRepoProvider).saveSettings(s);
    refreshAll(ref);
  }

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final now = ref.read(clockProvider)();
      final file = await exportBackup(ref.read(databaseProvider), await getTemporaryDirectory(), now);
      final r = await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: 'Backup Kanji'));
      if (r.status == ShareResultStatus.dismissed) return;
      await _save(ref, (await ref.read(userRepoProvider).settings())..lastBackupAt = now);
      messenger.showSnackBar(const SnackBar(content: Text('Backup dibuat.')));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Backup gagal dibuat.')));
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final picked = await FilePicker.pickFiles();
    final path = picked.isEmpty ? null : picked.first.path;
    if (path == null || !context.mounted) return;
    final f = File(path);
    if (await validateBackup(f) case BackupInvalid(:final reason)) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Backup tidak bisa dipakai'),
          content: Text(reason),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
        ),
      );
      return;
    }
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pulihkan dari backup'),
        content: const Text('Progres di HP ini akan diganti dengan isi backup. Lanjutkan?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Pulihkan')),
        ],
      ),
    );
    if (ok != true) return;
    final env = ref.read(appEnvProvider);
    final db = ref.read(databaseProvider);
    try {
      await restoreBackup(f, userDb: File('${env.dir.path}/user.db'), closeDb: db.close, now: DateTime.now());
    } on BackupException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.reason)));
      }
      return;
    }
    await env.restart();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ref.watch(settingsProvider).when(
            loading: () => const LoadingView(),
            error: (_, _) => ErrorView('Pengaturan gagal dimuat.', onRetry: () => ref.invalidate(settingsProvider)),
            data: (s) => _body(context, ref, s),
          ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, Settings s) {
    final c = context.kc;
    final label = TextStyle(fontSize: 16, color: c.ink);
    final section = TextStyle(fontSize: 13, color: c.muted, fontWeight: FontWeight.w600);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
          child: Row(children: [
            Expanded(child: Text('Kanji baru per hari', style: label)),
            IconButton(
              tooltip: 'Kurangi',
              onPressed: s.newPerDay > 1 ? () => _save(ref, s..newPerDay -= 1) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 36,
              child: Text('${s.newPerDay}', textAlign: TextAlign.center, style: label.copyWith(fontWeight: FontWeight.w600)),
            ),
            IconButton(
              tooltip: 'Tambah',
              onPressed: s.newPerDay < 40 ? () => _save(ref, s..newPerDay += 1) : null,
              icon: const Icon(Icons.add),
            ),
          ]),
        ),
        SwitchListTile(
          title: Text('Tampilkan romaji', style: label),
          value: s.romaji,
          onChanged: (v) => _save(ref, s..romaji = v),
        ),
        ListTile(
          title: Text('Batas rem ulangan', style: label),
          subtitle: Text('Kalau ulangan menumpuk melewati batas ini, kanji baru dikurangi.',
              style: TextStyle(fontSize: 13, color: c.muted)),
          trailing: DropdownButton<int>(
            value: _brakeOptions.contains(s.brakeLimit) ? s.brakeLimit : null,
            underline: const SizedBox.shrink(),
            items: [
              for (final v in _brakeOptions) DropdownMenuItem(value: v, child: Text(v == 0 ? 'Mati' : '$v')),
            ],
            onChanged: (v) {
              if (v != null) _save(ref, s..brakeLimit = v);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text('Tema', style: label),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Ikut sistem')),
              ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => _save(ref, s..themeMode = v.first),
          ),
        ),
        const SizedBox(height: 24),
        Divider(color: c.line),
        Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('DATA', style: section)),
        ListTile(
          title: Text('Backup progres', style: label),
          subtitle: Text(
            s.lastBackupAt == null ? 'Belum pernah backup.' : 'Terakhir: ${_date(s.lastBackupAt!)}',
            style: TextStyle(fontSize: 13, color: c.muted),
          ),
          onTap: () => _backup(context, ref),
        ),
        ListTile(
          title: Text('Pulihkan dari backup', style: label),
          onTap: () => _restore(context, ref),
        ),
        Divider(color: c.line),
        ListTile(
          title: Text('Tentang', style: label),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen())),
        ),
      ],
    );
  }
}

String _date(DateTime d) => '${d.day}/${d.month}/${d.year}';
