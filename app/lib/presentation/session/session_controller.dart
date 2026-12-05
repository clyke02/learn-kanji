import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/services/session_engine.dart';
import '../../domain/services/srs.dart';

/// State layar sesi di atas [SessionEngine]: langkah aktif, detail kanjinya, dan durasi tiap kartu.
class SessionController extends GetxController {
  SessionController({this.extraNew = 0});

  /// Kanji baru tambahan di luar kuota harian ("Tambah 5 kanji").
  final int extraNew;

  final UserRepository _user = Get.find();
  final ContentRepository _content = Get.find();
  final Srs _srs = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();
  late final _engine = SessionEngine(user: _user, content: _content, srs: _srs, clock: _clock.now);

  final mnemonic = TextEditingController();
  final _watch = Stopwatch();
  String? _detailFor;
  bool romaji = true;

  final ready = false.obs;
  final failed = false.obs;
  final busy = false.obs;
  final revealed = false.obs;
  final step = Rx<SessionStep>(const DoneStep(0, 0));
  final detail = Rxn<KanjiDetail>();

  ({int done, int total}) get progress => _engine.progress;

  /// Sebelum siap, setelah selesai, atau saat galat, kembali langsung keluar tanpa dialog.
  bool get canLeaveFreely => !ready.value || failed.value || step.value is DoneStep;

  @override
  void onInit() {
    super.onInit();
    _begin();
  }

  @override
  void onClose() {
    _changes.notify();
    mnemonic.dispose();
    super.onClose();
  }

  Future<void> _begin() async {
    try {
      romaji = (await _user.settings()).romaji;
      await _engine.start(extraNew: extraNew);
      await _sync();
      ready.value = true;
    } catch (_) {
      failed.value = true;
    }
  }

  Map<Grade, Duration> intervals(CardState c) => _srs.preview(c, _clock.now());

  void reveal() => revealed.value = true;

  Future<void> grade(Grade g) => _run(() => _engine.grade(g, durationMs: _watch.elapsedMilliseconds));

  Future<void> nextLesson() => _run(() async {
        await _saveMnemonic();
        await _engine.nextLesson();
      });

  Future<void> _saveMnemonic() async {
    final d = detail.value;
    final text = mnemonic.text.trim();
    if (d == null || text == (d.note?.mnemonic ?? '')) return;
    await _user.saveNote(d.noteOrEmpty.withMnemonic(text.isEmpty ? null : text));
    _detailFor = null; // muat ulang catatan kalau kanji yang sama muncul lagi
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy.value) return;
    busy.value = true;
    try {
      await action();
      await _sync();
    } catch (_) {
      failed.value = true;
    } finally {
      busy.value = false;
    }
  }

  /// Muat detail kanji langkah aktif, reset jawaban dan stopwatch, lalu tampilkan langkahnya.
  Future<void> _sync() async {
    final current = _engine.current;
    final literal = switch (current) {
      ReviewStep(:final card) => card.literal,
      LessonStep(:final literal, :final kind) when kind == CardKind.kanji => literal,
      LessonStep() || ChoiceStep() || DoneStep() => null,
    };
    if (literal != null && literal != _detailFor) {
      detail.value = await _content.detail(literal, user: _user);
      _detailFor = literal;
      mnemonic.text = detail.value?.note?.mnemonic ?? '';
    }
    revealed.value = false;
    _watch
      ..reset()
      ..start();
    step
      ..value = current
      ..refresh();
  }
}
