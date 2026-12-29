import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/bottom_actions.dart';
import '../../core/widgets/controller_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/entities.dart';
import '../session/widgets/session_header.dart';
import 'quiz_controller.dart';
import 'widgets/quiz_question_view.dart';
import 'widgets/quiz_result_view.dart';

/// Latihan lengkapi kalimat: sampai 10 soal, umpan balik tiap soal, lalu skor. Keluar kapan saja.
class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key});

  @override
  Widget build(BuildContext context) => ControllerScope<QuizController>(
    create: QuizController.new,
    builder: (context, c) => Scaffold(body: SafeArea(child: Obx(() => _body(context, c)))),
  );

  Widget _body(BuildContext context, QuizController c) {
    final List<QuizQuestion> qs;
    switch (c.state.value) {
      case AsyncLoading():
        return const LoadingView();
      case AsyncFailure():
        return ErrorView('Latihan gagal dimuat.', onRetry: c.restart);
      case AsyncData(:final value):
        qs = value;
    }
    void done() => context.pop<void>();
    if (qs.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(child: EmptyView('Belum ada kalimat yang semua kanjinya sudah kamu pelajari.')),
          BottomActions(
            children: [FilledButton(onPressed: done, child: const Text('Kembali'))],
          ),
        ],
      );
    }
    if (c.finished.value) {
      return QuizResultView(total: qs.length, wrong: c.wrong, onAgain: c.restart, onDone: done);
    }
    final i = c.index.value, chosen = c.chosen.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SessionHeader(title: 'Latihan', done: i, total: qs.length, onClose: done, closeTooltip: 'Keluar dari latihan'),
        Expanded(
          child: ListView(
            key: ValueKey(i), // soal baru mulai dari atas
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [QuizQuestionView(question: qs[i], chosen: chosen, onPick: c.pick)],
          ),
        ),
        if (chosen != null)
          BottomActions(
            children: [FilledButton(onPressed: c.next, child: Text(c.isLast ? 'Lihat hasil' : 'Lanjut'))],
          ),
      ],
    );
  }
}
