import 'package:get/get.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/exam_service.dart';

/// Satu ujian: soal, jawaban dan waktunya, lalu hasil. Hasil hanya disimpan setelah soal terakhir.
class ExamController extends GetxController with AsyncLoader {
  ExamController(this.level);

  final int level;
  final ExamService _exams = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();

  final state = Rx<AsyncState<List<ExamQuestion>>>(const AsyncLoading());
  final index = 0.obs;
  final result = Rxn<ExamAttempt>();

  /// Semua soal dijawab tapi hasilnya gagal disimpan.
  final saveFailed = false.obs;
  final _chosen = <int>[], _ms = <int>[];
  DateTime _shownAt = DateTime(0);

  /// Jawaban salah, urut soal; terisi bersama [result].
  List<({ExamQuestion q, int chosen})> wrong = const [];

  /// Sebelum soal tampil atau setelah ada hasil, keluar tanpa konfirmasi.
  bool get canLeaveFreely => state.value is! AsyncData || result.value != null;

  @override
  void onInit() {
    super.onInit();
    loadInto(state, () async {
      final qs = await _exams.build(level);
      if (qs.isEmpty) throw StateError('Belum ada kata soal untuk N$level');
      _shownAt = _clock.now();
      return qs;
    });
  }

  Future<void> pick(int option) async {
    final qs = state.value.valueOrNull;
    if (qs == null || result.value != null || _chosen.length == qs.length) return;
    final now = _clock.now();
    _chosen.add(option);
    _ms.add(now.difference(_shownAt).inMilliseconds);
    _shownAt = now;
    if (_chosen.length < qs.length) {
      index.value++;
      return;
    }
    await _save(qs);
  }

  /// Simpan lagi jawaban yang sama setelah penyimpanan gagal.
  Future<void> retrySave() async {
    final qs = state.value.valueOrNull;
    if (qs == null || !saveFailed.value) return;
    await _save(qs);
  }

  Future<void> _save(List<ExamQuestion> qs) async {
    saveFailed.value = false;
    try {
      final a = await _exams.submit(level, qs, _chosen, _ms);
      wrong = [for (final (i, q) in qs.indexed) if (_chosen[i] != q.correct) (q: q, chosen: _chosen[i])];
      result.value = a;
      _changes.notify();
    } catch (_) {
      saveFailed.value = true; // jawaban tetap di _chosen, jadi bisa dicoba lagi
    }
  }
}
