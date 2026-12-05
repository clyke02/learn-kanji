import 'package:get/get.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';
import '../shared/card_status.dart';
import '../shared/widgets/edit_meaning_dialog.dart';

typedef VocabDetailData = ({VocabDetail? detail, bool romaji});

class VocabDetailController extends GetxController with AsyncLoader {
  VocabDetailController(this.vocabId);

  final String vocabId;
  final UserRepository _user = Get.find();
  final ContentRepository _content = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();

  final state = Rx<AsyncState<VocabDetailData>>(const AsyncLoading());
  late final Worker _reload;

  @override
  void onInit() {
    super.onInit();
    load();
    // Arti kanji penyusun bisa diedit di detail kanji yang dibuka dari sini.
    _reload = ever(_changes.version, (_) => load());
  }

  @override
  void onClose() {
    _reload.dispose();
    super.onClose();
  }

  Future<void> load() => loadInto(state, () async => (
        detail: await _content.vocab(vocabId, user: _user),
        romaji: (await _user.settings()).romaji,
      ));

  Future<void> applyEdit(EditResult r) async {
    final d = state.value.valueOrNull?.detail;
    if (d == null) return;
    final note = d.noteOrEmpty;
    // Teks yang tidak diubah mempertahankan keadaan sebelumnya; kosong berarti kembali ke asli.
    String? pick(String text, String shown, String? current) =>
        text == shown ? current : (text.isEmpty ? null : text);
    await _user.saveVocabNote(r.reset
        ? VocabNote(vocabId: vocabId)
        : VocabNote(
            vocabId: vocabId,
            meaningOverride: pick(r.meaning, d.entry.meaning, note.meaningOverride),
            readingOverride: pick(r.reading, d.entry.reading, note.readingOverride),
          ));
    _changes.notify();
    await load();
  }

  String status(CardState? card) => cardStatusText(card, _clock.now());
}
