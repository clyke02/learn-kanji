import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/controller_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../core/utils/navigation.dart';
import '../shared/widgets/edit_meaning_dialog.dart';
import '../shared/widgets/kanji_answer.dart';
import '../vocab_detail/vocab_detail_screen.dart';
import '../writing/writing_screen.dart';
import 'kanji_detail_controller.dart';
import 'widgets/detail_header.dart';
import 'widgets/example_vocab.dart';
import 'widgets/other_readings_tile.dart';
import 'widgets/similar_kanji.dart';

class KanjiDetailScreen extends StatelessWidget {
  const KanjiDetailScreen(this.literal, {super.key});

  final String literal;

  @override
  Widget build(BuildContext context) => ControllerScope<KanjiDetailController>(
        create: () => KanjiDetailController(literal),
        builder: (context, c) => Scaffold(
          appBar: AppBar(title: Text(literal, style: const TextStyle(fontFamily: kanjiFont))),
          body: Obx(() => AsyncStateView<DetailData>(
                state: c.state.value,
                errorMessage: 'Detail kanji gagal dimuat.',
                onRetry: c.load,
                builder: (x) => x.detail == null
                    ? const EmptyView('Kanji ini tidak ada di data aplikasi.')
                    : _DetailBody(c, x),
              )),
        ),
      );
}

class _DetailBody extends StatelessWidget {
  const _DetailBody(this.c, this.x);

  final KanjiDetailController c;
  final DetailData x;

  Future<void> _edit(BuildContext context) async {
    final r = await EditMeaningDialog.show(context, meaning: x.detail!.meaning, reading: c.shownReadings);
    if (r != null) await c.applyEdit(r);
  }

  @override
  Widget build(BuildContext context) {
    final d = x.detail!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        DetailHeader(d),
        const SizedBox(height: 16),
        KanjiAnswer(d, romaji: x.romaji),
        if (d.edited) ...[
          const SizedBox(height: 6),
          Text('diedit', style: context.smallStyle.copyWith(fontStyle: FontStyle.italic)),
        ],
        if (d.otherReadings.isNotEmpty) OtherReadingsTile(d.otherReadings, romaji: x.romaji),
        if (d.similar.isNotEmpty) ...[
          const SizedBox(height: 8),
          SimilarKanji(
            d.similar,
            onOpen: (s) => context.push<void>(KanjiDetailScreen(s)),
          ),
        ],
        const SizedBox(height: 16),
        Text(c.statusText(d), style: context.bodyStyle.copyWith(fontSize: 15)),
        const SizedBox(height: 20),
        TextField(
          controller: c.mnemonic,
          focusNode: c.mnemonicFocus,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (_) => c.saveMnemonic(),
          decoration: const InputDecoration(labelText: 'Mnemonik kamu'),
        ),
        const SizedBox(height: 20),
        if (d.hasStrokes) ...[
          OutlinedButton(
            onPressed: () => context.push<void>(WritingScreen(d.literal)),
            child: const Text('Latihan menulis'),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton(onPressed: () => _edit(context), child: const Text('Edit arti dan bacaan')),
        if (d.card == null) ...[
          const SizedBox(height: 8),
          if (x.queued)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text('Ada di antrean hafalan', textAlign: TextAlign.center, style: context.mutedStyle.copyWith(fontSize: 14)),
            )
          else
            FilledButton(onPressed: c.enqueue, child: const Text('Tambahkan ke hafalan')),
        ],
        if (x.examples.isNotEmpty) ...[
          const SizedBox(height: 32),
          ExampleVocab(x.examples, onOpen: (e) => context.push<void>(VocabDetailScreen(e.id))),
        ],
      ],
    );
  }
}
