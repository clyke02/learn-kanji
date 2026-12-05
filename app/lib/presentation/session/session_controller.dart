import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/services/reminders.dart';
import '../../domain/services/session_engine.dart';
import '../../domain/services/srs.dart';

/// Soal pilihan ganda yang baru dijawab. Tetap tampil sampai pengguna menekan Lanjut;
/// penilaiannya sudah tersimpan.
class ChoiceFeedback {
  const ChoiceFeedback(this.step, this.chosen, this.detail);
  final ChoiceStep step;
  final int chosen;
  final VocabDetail? detail;
}

/// State layar sesi di atas [SessionEngine]: langkah aktif, detail kanji/katanya, dan durasi tiap kartu.
class SessionController extends GetxController {
  SessionController({this.extraNew = 0});

  /// Kartu baru tambahan di luar kuota harian ("Tambah 5 kartu").
  final int extraNew;

  final UserRepository _user = Get.find();
  final ContentRepository _content = Get.find();
  final Srs _srs = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();
  final ReminderService _reminders = Get.find();
  bool _remindersSynced = false;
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

  /// Detail kanji untuk langkah kanji.
  final detail = Rxn<KanjiDetail>();

  /// Detail kata untuk langkah kosakata.
  final vocab = Rxn<VocabDetail>();
  final feedback = Rxn<ChoiceFeedback>();

  ({int done, int total}) get progress => _engine.progress;

  /// Langkah yang sedang tampil: soal yang baru dijawab selama umpan baliknya masih terbuka.
  SessionStep get shown => feedback.value?.step ?? step.value;

  /// Sebelum siap, setelah selesai, atau saat galat, kembali langsung keluar tanpa dialog.
  bool get canLeaveFreely => !ready.value || failed.value || (step.value is DoneStep && feedback.value == null);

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

  Future<void> grade(Grade g) => _run(() async {
        await _engine.grade(g, durationMs: _watch.elapsedMilliseconds);
        _syncReminders();
      });

  /// Setelah penilaian pertama tersimpan, hari ini sudah terhitung belajar: geser pengingat hari ini
  /// sekarang juga, jangan menunggu sesi ditutup (aplikasi bisa dimatikan di tengah sesi).
  void _syncReminders() {
    if (_remindersSynced) return;
    _remindersSynced = true;
    _reminders.refresh().ignore();
  }

  /// Jawab pilihan ganda. Penilaian langsung tersimpan; umpan balik tampil sampai [next].
  Future<void> pick(int option) async {
    final s = step.value;
    if (s is! ChoiceStep || feedback.value != null) return;
    final answered = vocab.value;
    await _run(() async {
      await _engine.answer(option, durationMs: _watch.elapsedMilliseconds);
      _syncReminders();
      feedback.value = ChoiceFeedback(s, option, answered);
    });
  }

  void next() {
    feedback.value = null;
    _watch
      ..reset()
      ..start();
  }

  Future<void> nextLesson() => _run(() async {
        await _saveMnemonic();
        await _engine.nextLesson();
      });

  Future<void> _saveMnemonic() async {
    final d = detail.value;
    final s = step.value;
    if (d == null || s is! LessonStep || s.kind != CardKind.kanji) return;
    final text = mnemonic.text.trim();
    if (text == (d.note?.mnemonic ?? '')) return;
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

  /// Muat detail kanji/kata langkah aktif, reset jawaban dan stopwatch, lalu tampilkan langkahnya.
  Future<void> _sync() async {
    final current = _engine.current;
    final cardId = switch (current) {
      ReviewStep(:final card) || ChoiceStep(:final card) => card.cardId,
      LessonStep(:final cardId) => cardId,
      DoneStep() => null,
    };
    if (cardId != null && cardId != _detailFor) {
      final key = CardState.keyOf(cardId);
      if (CardState.kindOf(cardId) == CardKind.kanji) {
        detail.value = await _content.detail(key, user: _user);
        mnemonic.text = detail.value?.note?.mnemonic ?? '';
      } else {
        vocab.value = await _content.vocab(key, user: _user);
      }
      _detailFor = cardId;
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
