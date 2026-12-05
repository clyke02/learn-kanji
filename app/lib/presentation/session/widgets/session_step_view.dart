import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/state_views.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/services/session_engine.dart';
import '../session_controller.dart';
import 'choice_view.dart';
import 'lesson_view.dart';
import 'review_view.dart';
import 'vocab_lesson_view.dart';

/// Isi kartu untuk langkah yang sedang tampil.
class SessionStepView extends StatelessWidget {
  const SessionStepView(this.c, {super.key});

  final SessionController c;

  @override
  Widget build(BuildContext context) => Obx(() => _build());

  Widget _build() {
    final f = c.feedback.value;
    final step = c.shown;
    final d = c.detail.value, v = c.vocab.value;
    return switch (step) {
      ChoiceStep(:final question) when f != null =>
        ChoiceView(question: question, romaji: c.romaji, onPick: (_) {}, chosen: f.chosen, detail: f.detail),
      ChoiceStep(:final question) => ChoiceView(question: question, romaji: c.romaji, onPick: c.pick),
      LessonStep(kind: CardKind.kanji) when d != null =>
        LessonView(step: step, detail: d, romaji: c.romaji, mnemonic: c.mnemonic),
      LessonStep() when v != null => VocabLessonView(step: step, detail: v, romaji: c.romaji),
      ReviewStep() when d != null => ReviewView(detail: d, revealed: c.revealed.value, romaji: c.romaji),
      _ => const ErrorView('Kartu ini tidak ditemukan.'),
    };
  }
}
