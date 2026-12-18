import 'dart:math';

import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/controller_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/entities.dart';
import 'widgets/writing_mode_bar.dart';
import 'widgets/writing_pad.dart';
import 'writing_controller.dart';

/// Latihan menulis satu kanji: animasi urutan, jiplak, bayangan samar, dan kotak kosong.
class WritingScreen extends StatelessWidget {
  const WritingScreen(this.literal, {super.key});

  final String literal;

  @override
  Widget build(BuildContext context) => ControllerScope<WritingController>(
        create: () => WritingController(literal),
        builder: (context, c) => Scaffold(
          appBar: AppBar(title: Text(literal, style: const TextStyle(fontFamily: kanjiFont))),
          body: Obx(() => AsyncStateView<List<Stroke>>(
                state: c.state.value,
                errorMessage: 'Data goresan gagal dimuat.',
                onRetry: c.load,
                builder: (s) => s.isEmpty ? const EmptyView('Urutan goresan untuk kanji ini belum ada.') : _Body(c),
              )),
        ),
      );
}

class _Body extends StatelessWidget {
  const _Body(this.c);

  final WritingController c;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final size = min(box.maxWidth - 48, box.maxHeight * 0.5);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.fromLTRB(24, 8, 24, 0), child: WritingModeBar(c)),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
            child: Obx(() => Text(c.mode.value.help, style: context.mutedStyle)),
          ),
          Center(child: WritingPad(c, size: size)),
          Expanded(child: Obx(() => ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), children: [
                if (c.mode.value != WritingMode.urutan) Text(c.status, style: context.bodyStyle),
                if (c.message.value case final m?) ...[
                  const SizedBox(height: 6),
                  Text(m, style: context.bodyStyle.copyWith(color: context.kc.shu)),
                ],
                const SizedBox(height: 16),
                ..._actions(context),
              ]))),
        ]);
      });

  List<Widget> _actions(BuildContext context) {
    if (c.mode.value == WritingMode.urutan) {
      return [
        OutlinedButton(onPressed: () => c.replay.value++, child: const Text('Putar ulang')),
        const SizedBox(height: 8),
        FilledButton(onPressed: () => c.setMode(WritingMode.jiplak), child: const Text('Mulai menulis')),
      ];
    }
    final next = c.nextMode;
    return [
      OutlinedButton(onPressed: c.reset, child: const Text('Ulangi')),
      if (c.finished) ...[
        const SizedBox(height: 8),
        FilledButton(
          onPressed: next == null ? () => context.pop<void>() : () => c.setMode(next),
          child: Text(next == null ? 'Selesai' : 'Lanjut ke ${next.label}'),
        ),
      ],
    ];
  }
}
