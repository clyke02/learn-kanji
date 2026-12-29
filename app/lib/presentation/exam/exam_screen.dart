import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/navigation.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/controller_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/entities.dart';
import '../session/widgets/session_header.dart';
import 'exam_controller.dart';
import 'widgets/exam_question_view.dart';
import 'widgets/exam_result_view.dart';

/// Ujian level [level] (spec bagian 5): 20 soal tanpa umpan balik, lalu hasil.
class ExamScreen extends StatelessWidget {
  const ExamScreen(this.level, {super.key});

  final int level;

  @override
  Widget build(BuildContext context) => ControllerScope<ExamController>(
        create: () => ExamController(level),
        builder: (context, c) => _ExamView(c),
      );
}

class _ExamView extends StatelessWidget {
  const _ExamView(this.c);

  final ExamController c;

  Future<void> _confirmExit(BuildContext context) async {
    final leave = await showConfirmDialog(
      context,
      title: 'Keluar dari ujian?',
      message: 'Jawabanmu tidak disimpan.',
      cancelLabel: 'Lanjutkan',
      confirmLabel: 'Keluar',
    );
    if (leave && context.mounted) context.pop<void>();
  }

  @override
  Widget build(BuildContext context) => Obx(() => PopScope(
        canPop: c.canLeaveFreely,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmExit(context);
        },
        child: Scaffold(body: SafeArea(child: _body(context))),
      ));

  Widget _body(BuildContext context) {
    final List<ExamQuestion> qs;
    switch (c.state.value) {
      case AsyncLoading():
        return const LoadingView();
      case AsyncFailure():
        return ErrorView('Ujian gagal dimuat.', onRetry: () => context.pop<void>());
      case AsyncData(:final value):
        qs = value;
    }
    if (c.saveFailed.value) return ErrorView('Hasil ujian gagal disimpan.', onRetry: c.retrySave);
    if (c.result.value case final a?) {
      return ExamResultView(attempt: a, wrong: c.wrong, onDone: () => context.pop<void>());
    }
    final i = c.index.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SessionHeader(
        title: 'Ujian N${c.level}',
        done: i,
        total: qs.length,
        onClose: () => _confirmExit(context),
        closeTooltip: 'Keluar dari ujian',
      ),
      Expanded(
        child: ListView(
          key: ValueKey(i), // soal baru mulai dari atas
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [ExamQuestionView(question: qs[i], level: c.level, onPick: c.pick)],
        ),
      ),
    ]);
  }
}
