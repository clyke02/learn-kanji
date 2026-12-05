import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/bottom_actions.dart';
import '../../../domain/services/session_engine.dart';
import '../session_controller.dart';
import 'grade_bar.dart';

/// Tombol bawah sesuai langkah. Soal pilihan ganda tidak punya tombol: opsinya adalah aksinya.
class SessionActions extends StatelessWidget {
  const SessionActions(this.c, {super.key});

  final SessionController c;

  @override
  Widget build(BuildContext context) => Obx(() => _build(context));

  Widget _build(BuildContext context) {
    final busy = c.busy.value;
    final Widget? action = switch (c.shown) {
      ChoiceStep() when c.feedback.value != null =>
        FilledButton(onPressed: busy ? null : c.next, child: const Text('Lanjut')),
      ChoiceStep() || DoneStep() => null,
      LessonStep() => FilledButton(onPressed: busy ? null : c.nextLesson, child: const Text('Berikutnya')),
      ReviewStep(:final card) when c.revealed.value =>
        GradeBar(intervals: c.intervals(card), onGrade: c.grade, enabled: !busy),
      ReviewStep() => FilledButton(onPressed: c.reveal, child: const Text('Tampilkan jawaban')),
    };
    if (action == null) return const SizedBox(height: 16);
    return BottomActions(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [action]);
  }
}
