import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/content_repo.dart';
import '../domain/models.dart';
import '../domain/session.dart';
import '../providers.dart';
import 'theme.dart';
import 'widgets/genko_box.dart';
import 'widgets/grade_bar.dart';
import 'widgets/kanji_answer.dart';
import 'widgets/state_views.dart';

class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({super.key, this.extraNew = 0});

  /// Kanji baru tambahan di luar kuota harian ("Tambah 5 kanji").
  final int extraNew;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  late final SessionEngine _engine;
  late Future<void> _started;
  final _watch = Stopwatch();
  final _mnemonic = TextEditingController();
  KanjiDetail? _detail;
  String? _detailFor;
  bool _revealed = false, _busy = false, _romaji = true, _ready = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _engine = SessionEngine(
      user: ref.read(userRepoProvider),
      content: ref.read(contentRepoProvider),
      srs: ref.read(srsProvider),
      clock: ref.read(clockProvider),
    );
    _started = _begin();
  }

  @override
  void dispose() {
    _mnemonic.dispose();
    super.dispose();
  }

  Future<void> _begin() async {
    _romaji = (await ref.read(userRepoProvider).settings()).romaji;
    await _engine.start(extraNew: widget.extraNew);
    await _loadStep();
    if (mounted) setState(() => _ready = true);
  }

  String? get _literal => switch (_engine.current) {
        ReviewStep(:final card) => card.literal,
        LessonStep(:final literal) => literal,
        DoneStep() => null,
      };

  Future<void> _loadStep() async {
    final l = _literal;
    if (l != null && l != _detailFor) {
      _detail = await ref.read(contentRepoProvider).detail(l, user: ref.read(userRepoProvider));
      _detailFor = l;
      _mnemonic.text = _detail?.note?.mnemonic ?? '';
    }
    _revealed = false;
    _watch
      ..reset()
      ..start();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _loadStep();
    } catch (e) {
      _error = e;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _grade(Grade g) => _run(() => _engine.grade(g, durationMs: _watch.elapsedMilliseconds));

  Future<void> _nextLesson() => _run(() async {
        final d = _detail;
        final text = _mnemonic.text.trim();
        if (d != null && text != (d.note?.mnemonic ?? '')) {
          await ref.read(userRepoProvider).saveNote(KanjiNote(
                literal: d.literal,
                mnemonic: text.isEmpty ? null : text,
                meaningOverride: d.note?.meaningOverride,
                readingOverride: d.note?.readingOverride,
              ));
          _detailFor = null; // muat ulang catatan kalau kanji yang sama muncul lagi
        }
        await _engine.nextLesson();
      });

  Future<void> _confirmExit() async {
    final end = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Akhiri sesi?'),
        content: const Text('Penilaian yang sudah kamu berikan tetap tersimpan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Lanjutkan')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Akhiri')),
        ],
      ),
    );
    if (end == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // Sebelum sesi siap atau setelah selesai, kembali langsung keluar tanpa dialog.
    final done = !_ready || _engine.current is DoneStep;
    return PopScope(
      canPop: done || _error != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        body: SafeArea(
          child: FutureBuilder<void>(
            future: _started,
            builder: (context, snap) {
              if (snap.hasError || _error != null) {
                return ErrorView('Sesi gagal dimuat.', onRetry: () => Navigator.of(context).pop());
              }
              if (snap.connectionState != ConnectionState.done) return const LoadingView();
              return _body(context);
            },
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final step = _engine.current;
    if (step is DoneStep) return _Done(step);
    final d = _detail;
    if (d == null) return const ErrorView('Kanji ini tidak ditemukan.');
    final isLesson = step is LessonStep;
    final isNew = isLesson || (step is ReviewStep && step.isNew);
    final p = _engine.progress;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Header(title: isNew ? 'Kanji baru' : 'Ulangan', done: p.done, total: p.total, onClose: _confirmExit),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            if (step is LessonStep)
              Text('Kanji baru ${step.index} / ${step.groupSize}',
                  style: TextStyle(fontSize: 14, color: context.kc.muted)),
            const SizedBox(height: 8),
            Center(child: GenkoBox(d.literal, size: 168)),
            const SizedBox(height: 24),
            if (step is LessonStep) ..._lesson(context, d),
            if (step is ReviewStep && !_revealed)
              Text('Ingat arti dan bacaannya',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: context.kc.muted)),
            if (step is ReviewStep && _revealed) KanjiAnswer(d, romaji: _romaji),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: switch (step) {
          LessonStep() => FilledButton(onPressed: _busy ? null : _nextLesson, child: const Text('Berikutnya')),
          ReviewStep(:final card) when _revealed => GradeBar(
              intervals: ref.read(srsProvider).preview(card, ref.read(clockProvider)()),
              onGrade: _grade,
              enabled: !_busy,
            ),
          _ => FilledButton(
              onPressed: () => setState(() => _revealed = true),
              child: const Text('Tampilkan jawaban'),
            ),
        },
      ),
    ]);
  }

  List<Widget> _lesson(BuildContext context, KanjiDetail d) {
    final c = context.kc;
    return [
      KanjiAnswer(d, romaji: _romaji),
      if (d.similar.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text('Mirip: ${d.similar.join('  ')}', style: TextStyle(fontSize: 14, color: c.muted)),
      ],
      const SizedBox(height: 20),
      TextField(
        controller: _mnemonic,
        minLines: 1,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Mnemonik kamu (opsional)'),
      ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.done, required this.total, required this.onClose});

  final String title;
  final int done, total;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 24, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          IconButton(onPressed: onClose, tooltip: 'Akhiri sesi', icon: const Icon(Icons.close)),
          Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: c.ink)),
          const Spacer(),
          Text('$done / $total', style: TextStyle(fontSize: 14, color: c.muted)),
        ]),
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 4,
              semanticsLabel: 'Progres sesi',
            ),
          ),
        ),
      ]),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done(this.step);

  final DoneStep step;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Spacer(),
        Text('Selesai untuk hari ini',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: c.ink)),
        const SizedBox(height: 8),
        Text('${step.reviewed} ulangan · ${step.learned} kanji baru',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: c.muted)),
        const Spacer(),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Kembali')),
      ]),
    );
  }
}
