import 'package:get/get.dart';

import '../../core/state/async_state.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/quiz_service.dart';

/// Satu putaran latihan lengkapi kalimat. Tidak ada yang disimpan.
class QuizController extends GetxController with AsyncLoader {
  final QuizService _quiz = Get.find();

  final state = Rx<AsyncState<List<QuizQuestion>>>(const AsyncLoading());
  final index = 0.obs;

  /// Opsi yang dipilih untuk soal ini; null = belum dijawab.
  final chosen = RxnInt();
  final finished = false.obs;

  /// Jawaban salah, urut soal.
  final wrong = <({QuizQuestion q, int chosen})>[];

  List<QuizQuestion> get questions => state.value.valueOrNull ?? const [];
  bool get isLast => index.value == questions.length - 1;

  @override
  void onInit() {
    super.onInit();
    restart();
  }

  Future<void> restart() async {
    state.value = const AsyncLoading();
    index.value = 0;
    chosen.value = null;
    finished.value = false;
    wrong.clear();
    await loadInto(state, _quiz.build);
  }

  void pick(int option) {
    if (chosen.value != null || finished.value || questions.isEmpty) return;
    final q = questions[index.value];
    if (option != q.correct) wrong.add((q: q, chosen: option));
    chosen.value = option;
  }

  void next() {
    if (chosen.value == null) return;
    if (isLast) {
      finished.value = true;
    } else {
      index.value++;
      chosen.value = null;
    }
  }
}
