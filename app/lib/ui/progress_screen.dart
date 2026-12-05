import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import 'theme.dart';
import 'widgets/state_views.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.kc;
    return Scaffold(
      body: SafeArea(
        child: ref.watch(progressProvider).when(
              loading: () => const LoadingView(),
              error: (_, _) => ErrorView('Progres gagal dimuat.', onRetry: () => ref.invalidate(progressProvider)),
              data: (p) {
                final any = p.levels.values.any((l) => l.introduced > 0);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                  children: [
                    Text('Progres', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: c.ink)),
                    const SizedBox(height: 4),
                    Text('Ulangan hari ini: ${p.reviewsToday}', style: TextStyle(fontSize: 15, color: c.muted)),
                    const SizedBox(height: 24),
                    if (!any)
                      const EmptyView('Belum ada kanji yang dipelajari.')
                    else
                      for (final e in p.levels.entries) ...[
                        _LevelProgressRow(level: e.key, p: e.value),
                        const SizedBox(height: 20),
                      ],
                  ],
                );
              },
            ),
      ),
    );
  }
}

class _LevelProgressRow extends StatelessWidget {
  const _LevelProgressRow({required this.level, required this.p});

  final int level;
  final LevelProgress p;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    double frac(int n) => p.total == 0 ? 0 : n / p.total;
    return Semantics(
      label: 'N$level: ${p.introduced} diperkenalkan, ${p.mastered} dikuasai, dari ${p.total}',
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('N$level', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.ink)),
        const SizedBox(height: 2),
        Text('${p.introduced} diperkenalkan · ${p.mastered} dikuasai · ${p.total} total',
            style: TextStyle(fontSize: 14, color: c.muted)),
        const SizedBox(height: 8),
        // Bar ganda: diperkenalkan (border) di bawah, dikuasai (ink) di atas.
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 6,
            child: Stack(fit: StackFit.expand, children: [
              ColoredBox(color: c.line),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: frac(p.introduced),
                child: ColoredBox(color: c.border),
              ),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: frac(p.mastered),
                child: ColoredBox(color: c.ink),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
