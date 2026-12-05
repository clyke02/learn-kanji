import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import 'session_screen.dart';
import 'settings_screen.dart';
import 'theme.dart';
import 'widgets/state_views.dart';

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// `Sabtu, 5 Des`
String formatTanggal(DateTime d) => '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]}';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref, Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    refreshAll(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return Scaffold(
      body: SafeArea(
        child: today.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView('Data hari ini gagal dimuat.', onRetry: () => refreshAll(ref)),
          data: (t) => _Today(
            t,
            onStart: () => _open(context, ref, const SessionScreen()),
            onAddFive: () => _open(context, ref, const SessionScreen(extraNew: 5)),
            onSettings: () => _open(context, ref, const SettingsScreen()),
          ),
        ),
      ),
    );
  }
}

class _Today extends StatelessWidget {
  const _Today(this.t, {required this.onStart, required this.onAddFive, required this.onSettings});

  final TodayData t;
  final VoidCallback onStart, onAddFive, onSettings;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final p = t.plan;
    final minutes = (p.estimate.inSeconds + 59) ~/ 60;
    final nothingLeft = p.dueCount == 0 && p.newQuota == 0;
    final active = t.activeLevel;
    final muted = TextStyle(fontSize: 15, color: c.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 12, 24),
            children: [
              Row(children: [
                Expanded(child: Text(formatTanggal(t.now), style: muted)),
                TextButton(onPressed: onSettings, child: const Text('Pengaturan')),
              ]),
              const SizedBox(height: 32),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Ulangan jatuh tempo', style: muted),
                  Text('${p.dueCount}',
                      style: TextStyle(fontSize: 56, fontWeight: FontWeight.w600, color: c.ink, height: 1.1)),
                  const SizedBox(height: 8),
                  if (nothingLeft)
                    Text('Tidak ada ulangan. Sampai besok.', style: TextStyle(fontSize: 16, color: c.ink))
                  else
                    Text('+ ${p.newQuota} kanji baru · ≈ $minutes menit', style: TextStyle(fontSize: 16, color: c.ink)),
                  if (p.braked) ...[
                    const SizedBox(height: 4),
                    Text('Ulangan sedang menumpuk, jadi kanji baru dikurangi dulu.',
                        style: TextStyle(fontSize: 13, color: c.muted)),
                  ],
                  const SizedBox(height: 32),
                  if (active == null)
                    Text('Semua kanji N5 sampai N2 sudah diperkenalkan.', style: muted)
                  else ...[
                    _LevelRow(level: active, progress: t.levels[active]!),
                    if (t.levels.containsKey(active - 1)) ...[
                      const SizedBox(height: 16),
                      Row(children: [
                        Text('N${active - 1}', style: TextStyle(fontSize: 15, color: c.muted, fontWeight: FontWeight.w600)),
                        const Spacer(),
                        Text('terkunci', style: muted),
                      ]),
                    ],
                  ],
                  if (t.backupDue) ...[
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(border: Border.all(color: c.line), borderRadius: BorderRadius.circular(6)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Sudah lebih dari 14 hari sejak backup terakhir.', style: TextStyle(fontSize: 15, color: c.ink)),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: onSettings, child: const Text('Backup sekarang')),
                      ]),
                    ),
                  ],
                ]),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (nothingLeft) ...[
              const FilledButton(onPressed: null, child: Text('Belajar lagi besok')),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: onAddFive, child: const Text('Tambah 5 kanji')),
            ] else
              FilledButton(onPressed: onStart, child: const Text('Mulai sesi')),
          ]),
        ),
      ],
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({required this.level, required this.progress});

  final int level;
  final LevelProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Text('N$level', style: TextStyle(fontSize: 15, color: c.ink, fontWeight: FontWeight.w600)),
        const Spacer(),
        Text('${progress.introduced} / ${progress.total} diperkenalkan', style: TextStyle(fontSize: 15, color: c.muted)),
      ]),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: progress.total == 0 ? 0 : progress.introduced / progress.total,
          minHeight: 4,
          semanticsLabel: 'Progres N$level',
        ),
      ),
    ]);
  }
}
