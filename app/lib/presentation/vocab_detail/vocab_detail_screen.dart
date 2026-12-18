import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/controller_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/word_boxes.dart';
import '../kanji_detail/kanji_detail_screen.dart';
import '../shared/widgets/edit_meaning_dialog.dart';
import '../shared/widgets/example_sentences.dart';
import '../shared/widgets/vocab_answer.dart';
import 'vocab_detail_controller.dart';
import 'widgets/vocab_kanji_list.dart';
import 'widgets/vocab_status.dart';

class VocabDetailScreen extends StatelessWidget {
  const VocabDetailScreen(this.vocabId, {super.key});

  final String vocabId;

  @override
  Widget build(BuildContext context) => ControllerScope<VocabDetailController>(
        create: () => VocabDetailController(vocabId),
        builder: (context, c) => Scaffold(
          appBar: AppBar(
            title: Text(vocabId.split('|').first, style: const TextStyle(fontFamily: kanjiFont)),
          ),
          body: Obx(() => AsyncStateView<VocabDetailData>(
                state: c.state.value,
                errorMessage: 'Detail kata gagal dimuat.',
                onRetry: c.load,
                builder: (x) => x.detail == null
                    ? const EmptyView('Kata ini tidak ada di data aplikasi.')
                    : _DetailBody(c, x),
              )),
        ),
      );
}

class _DetailBody extends StatelessWidget {
  const _DetailBody(this.c, this.x);

  final VocabDetailController c;
  final VocabDetailData x;

  Future<void> _edit(BuildContext context) async {
    final e = x.detail!.entry;
    final r = await EditMeaningDialog.show(
      context,
      meaning: e.meaning,
      reading: e.reading,
      readingLabel: 'Bacaan',
      readingHelper: null,
    );
    if (r != null) await c.applyEdit(r);
  }

  @override
  Widget build(BuildContext context) {
    final d = x.detail!;
    final e = d.entry;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      children: [
        WordBoxes(e.written),
        const SizedBox(height: 16),
        Wrap(spacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
          if (e.level > 0) Text('N${e.level}', style: context.labelStyle.copyWith(fontSize: 13)),
          if (!e.inPath) Text('di luar jalur belajar', style: context.smallStyle),
        ]),
        const SizedBox(height: 12),
        VocabAnswer(e, romaji: x.romaji),
        if (e.edited) ...[
          const SizedBox(height: 6),
          Text('diedit', style: context.smallStyle.copyWith(fontStyle: FontStyle.italic)),
        ],
        if (d.kanji.isNotEmpty) ...[
          const SizedBox(height: 20),
          VocabKanjiList(d.kanji, onOpen: (k) => context.push<void>(KanjiDetailScreen(k))),
        ],
        if (d.sentences.isNotEmpty) ...[
          const SizedBox(height: 24),
          ExampleSentences(d.sentences),
        ],
        const SizedBox(height: 20),
        VocabStatus(d, status: c.status),
        const SizedBox(height: 24),
        OutlinedButton(onPressed: () => _edit(context), child: const Text('Edit arti dan bacaan')),
      ],
    );
  }
}
