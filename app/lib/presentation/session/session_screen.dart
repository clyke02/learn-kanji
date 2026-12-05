import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/controller_scope.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/session_engine.dart';
import 'session_controller.dart';
import 'widgets/session_actions.dart';
import 'widgets/session_done_view.dart';
import 'widgets/session_header.dart';
import 'widgets/session_step_view.dart';
import '../../core/utils/navigation.dart';

class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key, this.extraNew = 0});

  final int extraNew;

  @override
  Widget build(BuildContext context) => ControllerScope<SessionController>(
        create: () => SessionController(extraNew: extraNew),
        builder: (context, c) => _SessionView(c),
      );
}

class _SessionView extends StatelessWidget {
  const _SessionView(this.c);

  final SessionController c;

  Future<void> _confirmExit(BuildContext context) async {
    final end = await showConfirmDialog(
      context,
      title: 'Akhiri sesi?',
      message: 'Penilaian yang sudah kamu berikan tetap tersimpan.',
      cancelLabel: 'Lanjutkan',
      confirmLabel: 'Akhiri',
    );
    if (end && context.mounted) context.pop<void>();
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
    if (c.failed.value) return ErrorView('Sesi gagal dimuat.', onRetry: () => context.pop<void>());
    if (!c.ready.value) return const LoadingView();
    final step = c.shown;
    if (step is DoneStep) return SessionDoneView(step, onBack: () => context.pop<void>());
    final p = c.progress;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SessionHeader(title: _title(step), done: p.done, total: p.total, onClose: () => _confirmExit(context)),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), children: [SessionStepView(c)]),
      ),
      SessionActions(c),
    ]);
  }

  static String _title(SessionStep s) => switch (s) {
        LessonStep(kind: CardKind.kanji) || ReviewStep(isNew: true) => 'Kanji baru',
        LessonStep() || ChoiceStep(isNew: true) => 'Kosakata baru',
        _ => 'Ulangan',
      };
}
