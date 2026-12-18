import 'package:get/get.dart';

import '../../core/state/async_state.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/services/stroke_checker.dart';

enum WritingMode {
  urutan('Urutan', 'Perhatikan urutan dan arah goresan.'),
  jiplak('Jiplak', 'Tulis di atas kanji abu-abu.'),
  samar('Samar', 'Bayangannya hampir hilang. Tulis dari ingatan.'),
  kosong('Kosong', 'Tulis dari ingatan.');

  const WritingMode(this.label, this.help);
  final String label, help;
}

/// Latihan menulis satu kanji. Tidak ada yang disimpan.
class WritingController extends GetxController with AsyncLoader {
  WritingController(this.literal);

  final String literal;
  final ContentRepository _content = Get.find();

  final state = Rx<AsyncState<List<Stroke>>>(const AsyncLoading());
  final mode = WritingMode.urutan.obs;
  final done = 0.obs, misses = 0.obs, missesHere = 0.obs;
  final message = RxnString();

  /// Naik setiap "Putar ulang" supaya animasi diulang.
  final replay = 0.obs;

  List<Stroke> get strokes => state.value.valueOrNull ?? const [];
  bool get finished => strokes.isNotEmpty && done.value == strokes.length;

  /// Indeks goresan yang ditampilkan sebagai petunjuk setelah 2 kali salah.
  int? get hint => !finished && missesHere.value >= 2 ? done.value : null;

  WritingMode? get nextMode =>
      mode.value == WritingMode.kosong ? null : WritingMode.values[mode.value.index + 1];

  String get status => !finished
      ? 'Goresan ${done.value} dari ${strokes.length}'
      : misses.value == 0
          ? 'Selesai tanpa salah.'
          : 'Selesai, ${misses.value} kali salah.';

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() =>
      loadInto(state, () async => [for (final p in await _content.strokePaths(literal)) Stroke.parse(p)]);

  void setMode(WritingMode m) {
    mode.value = m;
    reset();
  }

  void reset() {
    done.value = misses.value = missesHere.value = 0;
    message.value = null;
  }

  void submit(List<Pt> drawn) {
    if (finished || mode.value == WritingMode.urutan) return;
    final n = done.value + 1;
    switch (checkStroke(drawn, strokes, done.value)) {
      case StrokeIgnored():
        return;
      case StrokeAccepted():
        done.value++;
        missesHere.value = 0;
        message.value = null;
      case StrokeReversed():
        _miss('Arah goresan ke-$n terbalik.');
      case StrokeWrongOrder(:final actual):
        _miss('Itu goresan ke-${actual + 1}. Sekarang goresan ke-$n.');
      case StrokeMismatch():
        _miss('Belum pas dengan goresan ke-$n. Coba lagi.');
    }
  }

  void _miss(String text) {
    misses.value++;
    missesHere.value++;
    message.value = text;
  }
}
