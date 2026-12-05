import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';
import '../shared/card_status.dart';
import '../shared/widgets/edit_meaning_dialog.dart';

typedef DetailData = ({KanjiDetail? detail, List<VocabEntry> examples, bool queued, bool romaji});

class KanjiDetailController extends GetxController with AsyncLoader {
  KanjiDetailController(this.literal);

  final String literal;
  final UserRepository _user = Get.find();
  final ContentRepository _content = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();

  final state = Rx<AsyncState<DetailData>>(const AsyncLoading());
  final mnemonic = TextEditingController();
  final mnemonicFocus = FocusNode();
  bool _mnemonicLoaded = false;
  late final Worker _reload;

  KanjiDetail? get _d => state.value.valueOrNull?.detail;

  @override
  void onInit() {
    super.onInit();
    mnemonicFocus.addListener(() {
      if (!mnemonicFocus.hasFocus) saveMnemonic();
    });
    load();
    // Arti kanji atau kata contoh bisa diedit di layar yang dibuka dari sini.
    _reload = ever(_changes.version, (_) => load());
  }

  @override
  void onClose() {
    _reload.dispose();
    saveMnemonic();
    mnemonic.dispose();
    mnemonicFocus.dispose();
    super.onClose();
  }

  Future<void> load() => loadInto(state, () async {
        final d = await _content.detail(literal, user: _user);
        if (!_mnemonicLoaded) {
          mnemonic.text = d?.note?.mnemonic ?? '';
          _mnemonicLoaded = true;
        }
        return (
          detail: d,
          examples: d == null ? const <VocabEntry>[] : await _content.examples(literal, user: _user),
          queued: (await _user.priorityQueue()).contains(literal),
          romaji: (await _user.settings()).romaji,
        );
      });

  Future<void> _save(KanjiNote n) async {
    await _user.saveNote(n);
    _changes.notify();
    await load();
  }

  Future<void> saveMnemonic() async {
    final d = _d;
    final text = mnemonic.text.trim();
    if (d == null || text == (d.note?.mnemonic ?? '')) return;
    await _save(d.noteOrEmpty.withMnemonic(text.isEmpty ? null : text));
  }

  /// Bacaan utama yang sedang tampil, dalam format isian dialog.
  String get shownReadings => _d?.primaryReadings.map((r) => r.kana).join('、') ?? '';

  Future<void> applyEdit(EditResult r) async {
    final d = _d;
    if (d == null) return;
    final note = d.noteOrEmpty;
    if (r.reset) return _save(note.withOverrides());
    // Teks yang tidak diubah mempertahankan keadaan sebelumnya; kosong berarti kembali ke asli.
    String? pick(String text, String shown, String? current) =>
        text == shown ? current : (text.isEmpty ? null : text);
    await _save(note.withOverrides(
      meaning: pick(r.meaning, d.meaning, note.meaningOverride),
      reading: pick(r.reading, shownReadings, note.readingOverride),
    ));
  }

  Future<void> enqueue() async {
    await _user.enqueuePriority(literal);
    _changes.notify();
    await load();
  }

  String statusText(KanjiDetail d) => capitalize(cardStatusText(d.card, _clock.now()));
}
