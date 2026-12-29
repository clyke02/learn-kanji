import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/presentation/kanji_detail/kanji_detail_screen.dart';
import 'package:kanji_app/presentation/vocab_detail/vocab_detail_screen.dart';
import 'package:kanji_app/presentation/vocab_detail/widgets/vocab_kanji_list.dart';
import 'package:kanji_app/presentation/shared/widgets/furigana_text.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  Finder sentence(String ja) => find.byWidgetPredicate((w) => w is FuriganaText && w.ja == ja);
  Finder list() => find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

  /// Tombol Edit paling bawah: daftar bertahap baru tahu tinggi persisnya setelah digulir sampai habis.
  Future<void> toEditButton(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.text('Edit arti dan bacaan'), 200, scrollable: list());
    await tester.drag(list(), const Offset(0, -1000));
    await settle(tester);
  }

  final now = DateTime(2026, 12, 5, 10);
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  testWidgets('detail 休む: bacaan やすむ, arti, kanji 休, status belum dipelajari', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpScreen(tester, db, const VocabDetailScreen('休む|やすむ'), clock: () => now);
    expect(find.textContaining('やすむ'), findsWidgets);
    expect(find.textContaining('yasumu'), findsOneWidget);
    expect(find.text('beristirahat, libur, absen'), findsOneWidget);
    expect(find.text('N5'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Baca: belum dipelajari'), 200, scrollable: list());
    expect(find.text('Baca: belum dipelajari'), findsOneWidget);
    expect(find.text('Tulis: belum dipelajari'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^Kanji 休')));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Tambahkan ke hafalan'), 200, scrollable: list());
    expect(find.text('Tambahkan ke hafalan'), findsOneWidget, reason: 'detail kanji 休 terbuka');
    semantics.dispose();
  });

  testWidgets('edit arti kosakata: tersimpan, tanda diedit, Kembalikan menghapus', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('休む|やすむ'), clock: () => now);
    await toEditButton(tester);
    await tester.tap(find.text('Edit arti dan bacaan'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'rehat');
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    expect(find.text('rehat', skipOffstage: false), findsOneWidget);
    expect(find.text('diedit', skipOffstage: false), findsOneWidget);
    await toEditButton(tester);
    await tester.tap(find.text('Edit arti dan bacaan'));
    await settle(tester);
    await tester.tap(find.text('Kembalikan asli'));
    await settle(tester);
    expect(find.text('beristirahat, libur, absen', skipOffstage: false), findsOneWidget);
    expect(find.text('diedit', skipOffstage: false), findsNothing);
  });

  testWidgets('kata di luar jalur belajar diberi label dan tanpa status kartu', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('誰|だれ'), clock: () => now);
    expect(find.text('di luar jalur belajar'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Kata ini hanya ada di kamus, tidak masuk jalur belajar.'), 200,
        scrollable: list());
    expect(find.text('Kata ini hanya ada di kamus, tidak masuk jalur belajar.'), findsOneWidget);
    expect(find.textContaining('Baca:'), findsNothing);
  });

  testWidgets('kata JMdict 朝凪: label di luar jalur tanpa N0', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('朝凪|あさなぎ'), clock: () => now);
    expect(find.text('di luar jalur belajar'), findsOneWidget);
    expect(find.text('N0'), findsNothing);
    expect(find.text('Kata ini hanya ada di kamus, tidak masuk jalur belajar.'), findsOneWidget);
    expect(find.byType(VocabKanjiList), findsOneWidget);
  });

  testWidgets('kata kana saja ありがとう: tampil tanpa daftar kanji dan tanpa galat', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('ありがとう|ありがとう'), clock: () => now);
    expect(tester.takeException(), isNull);
    expect(find.text('ありがとう'), findsWidgets);
    expect(find.byType(VocabKanjiList), findsNothing);
  });

  testWidgets('ID kata tidak dikenal: pesan tidak ditemukan', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('運転|うんてんする'), clock: () => now);
    expect(find.text('Kata ini tidak ada di data aplikasi.'), findsOneWidget);
  });

  testWidgets('detail kanji 休 menampilkan tiga contoh dan membuka detail kosakata', (tester) async {
    await pumpScreen(tester, db, const KanjiDetailScreen('休'), clock: () => now);
    await tester.scrollUntilVisible(find.text('休む'), 200, scrollable: list());
    for (final w in ['休み', '休む', '夏休み']) {
      expect(find.text(w), findsOneWidget, reason: w);
    }
    await tester.ensureVisible(find.text('休む'));
    await settle(tester);
    await tester.tap(find.text('休む'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Baca: belum dipelajari'), 200, scrollable: list());
    expect(find.text('Baca: belum dipelajari'), findsOneWidget);
  });

  Future<void> editMeaning(WidgetTester tester, String text) async {
    await toEditButton(tester);
    await tester.tap(find.text('Edit arti dan bacaan'));
    await settle(tester);
    await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).first, text);
    await tester.tap(find.text('Simpan'));
    await settle(tester);
  }

  testWidgets('edit arti kata contoh lalu kembali: contoh di detail kanji ikut berubah', (tester) async {
    await pumpScreen(tester, db, const KanjiDetailScreen('休'), clock: () => now);
    await tester.scrollUntilVisible(find.text('休む'), 200, scrollable: list());
    await tester.ensureVisible(find.text('休む'));
    await settle(tester);
    await tester.tap(find.text('休む'));
    await settle(tester);
    await editMeaning(tester, 'rehat sebentar');
    await tester.pageBack();
    await settle(tester);
    expect(find.text('rehat sebentar'), findsOneWidget);
  });

  testWidgets('edit arti kanji lalu kembali: baris kanji di detail kosakata ikut berubah', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('休む|やすむ'), clock: () => now);
    final semantics = tester.ensureSemantics();
    await tester.tap(find.bySemanticsLabel(RegExp('^Kanji 休')));
    semantics.dispose();
    await settle(tester);
    await editMeaning(tester, 'rehat kanji');
    await tester.pageBack();
    await settle(tester);
    expect(find.text('rehat kanji'), findsOneWidget);
  });

  testWidgets('detail 休む: Contoh kalimat dengan kata ditebalkan dan terjemahan', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('休む|やすむ'), clock: () => now);
    await tester.scrollUntilVisible(find.text("Let's take a rest here."), 200, scrollable: list());
    expect(find.text('Contoh kalimat'), findsOneWidget);
    final f = tester.widget<FuriganaText>(sentence('ここで休みましょう。'));
    expect(f.ja.substring(f.start, f.start + f.length), '休みましょう', reason: 'kata yang ditebalkan');
    expect(f.ruby, contains((start: 3, length: 1, text: 'やす')));
  });

  testWidgets('detail 休む: romaji di antara kalimat dan terjemahan, kata ditebalkan', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('休む|やすむ'), clock: () => now);
    await tester.scrollUntilVisible(find.text("Let's take a rest here."), 200, scrollable: list());
    final romaji = find.text('koko de yasumimashō.', findRichText: true);
    final bold = <String>[];
    tester.widget<RichText>(romaji).text.visitChildren((s) {
      if (s is TextSpan && s.style?.fontWeight == FontWeight.w600) bold.add(s.text ?? '');
      return true;
    });
    expect(bold, ['yasumimashō']);
    final y = tester.getTopLeft(romaji).dy;
    expect(tester.getTopLeft(sentence('ここで休みましょう。')).dy, lessThan(y));
    expect(tester.getTopLeft(find.text("Let's take a rest here.")).dy, greaterThan(y));
  });

  testWidgets('kata tanpa kalimat (～日): tanpa judul Contoh kalimat', (tester) async {
    await pumpScreen(tester, db, const VocabDetailScreen('～日|～にち'), clock: () => now);
    expect(find.text('Edit arti dan bacaan', skipOffstage: false), findsOneWidget);
    expect(find.text('Contoh kalimat', skipOffstage: false), findsNothing);
  });
}
