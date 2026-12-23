import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/presentation/dictionary/dictionary_screen.dart';
import 'package:kanji_app/presentation/kanji_detail/kanji_detail_screen.dart';
import 'package:kanji_app/presentation/dictionary/widgets/kanji_result_tile.dart';
import 'package:kanji_app/presentation/shared/widgets/vocab_tile.dart';
import 'package:kanji_app/presentation/writing/writing_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  Finder detailList() => find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

  Future<void> tapScrolled(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(find.text(text), 200, scrollable: detailList());
    await tester.tap(find.text(text));
    await settle(tester);
  }

  /// Gulir kembali ke atas sampai [text] terlihat (arti ada di bagian atas detail).
  Future<void> showScrolled(WidgetTester tester, String text) =>
      tester.scrollUntilVisible(find.text(text), -200, scrollable: detailList());

  Future<void> openKyu(WidgetTester tester) async {
    await pumpScreen(tester, db, const DictionaryScreen());
    expect(find.text('Contoh: 休, やすむ, yasumu, istirahat, taberu'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'istirahat');
    await settle(tester);
    expect(find.text('休'), findsOneWidget);
    await tester.tap(find.text('休'));
    await settle(tester);
    expect(find.text('istirahat, libur'), findsOneWidget);
    expect(find.text('Bentuk tulisan tangan'), findsOneWidget);
    expect(find.text('Belum dipelajari'), findsOneWidget);
  }

  testWidgets('kanji level 0 嘘: baris hasil tanpa level, detail berlabel dan bisa ditambahkan', (tester) async {
    await pumpScreen(tester, db, const DictionaryScreen());
    await tester.enterText(find.byType(TextField), '嘘');
    await settle(tester);
    expect(find.byType(KanjiResultTile), findsOneWidget);
    expect(find.text('N0'), findsNothing);
    await tester.tap(find.byType(KanjiResultTile));
    await settle(tester);
    expect(find.text('di luar jalur belajar · 14 coretan'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Tambahkan ke hafalan'), 200, scrollable: detailList());
    expect(find.text('Tambahkan ke hafalan'), findsOneWidget);
  });

  testWidgets('kanji N1 凪: level tampil N1', (tester) async {
    await pumpScreen(tester, db, const DictionaryScreen());
    await tester.enterText(find.byType(TextField), '凪');
    await settle(tester);
    expect(find.text('N1'), findsOneWidget);
  });

  testWidgets('kanji yang tidak ada di data diberi pesan, yang ada tetap tampil', (tester) async {
    await pumpScreen(tester, db, const DictionaryScreen());
    await tester.enterText(find.byType(TextField), '朝仝');
    await settle(tester);
    expect(find.text('仝 tidak ada di data kamus.'), findsOneWidget);
    expect(find.byType(KanjiResultTile), findsOneWidget); // 朝
  });

  testWidgets('hanya kanji yang tidak ada: pesan, bukan "Tidak ditemukan"', (tester) async {
    await pumpScreen(tester, db, const DictionaryScreen());
    await tester.enterText(find.byType(TextField), '仝');
    await settle(tester);
    expect(find.text('仝 tidak ada di data kamus.'), findsOneWidget);
    expect(find.textContaining('Tidak ditemukan'), findsNothing);
  });

  testWidgets('cari 休: bagian Kanji dan Kosakata tampil, ketuk 休む membuka detail kosakata', (tester) async {
    await pumpScreen(tester, db, const DictionaryScreen());
    await tester.enterText(find.byType(TextField), '休');
    await settle(tester);
    expect(find.text('Kanji'), findsOneWidget);
    expect(find.text('Kosakata'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(tester.getSemantics(find.byType(KanjiResultTile).first), isSemantics(isButton: true, hasTapAction: true));
    expect(tester.getSemantics(find.byType(VocabTile).first), isSemantics(isButton: true, hasTapAction: true));
    semantics.dispose();
    final results = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('休む'), 200, scrollable: results);
    await tester.tap(find.text('休む'));
    await settle(tester);
    final detail = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).last;
    await tester.scrollUntilVisible(find.text('Baca: belum dipelajari'), 200, scrollable: detail);
    expect(find.text('Baca: belum dipelajari'), findsOneWidget);
  });

  testWidgets('tidak ditemukan', (tester) async {
    await pumpScreen(tester, db, const DictionaryScreen());
    await tester.enterText(find.byType(TextField), 'zzzqqq');
    await settle(tester);
    expect(find.text('Tidak ditemukan. Coba romaji atau arti dalam bahasa Inggris.'), findsOneWidget);
  });

  testWidgets('cari, buka detail, edit arti, kembalikan asli', (tester) async {
    await openKyu(tester);
    await tapScrolled(tester, 'Edit arti dan bacaan');
    await tester.enterText(find.widgetWithText(TextField, 'Arti'), 'rehat');
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    await showScrolled(tester, 'rehat');
    expect(find.text('rehat'), findsOneWidget);
    expect(find.text('diedit'), findsOneWidget);
    await tapScrolled(tester, 'Edit arti dan bacaan');
    await tester.tap(find.text('Kembalikan asli'));
    await settle(tester);
    await showScrolled(tester, 'istirahat, libur');
    expect(find.text('istirahat, libur'), findsOneWidget);
    expect(find.text('diedit'), findsNothing);
  });

  testWidgets('Tambahkan ke hafalan masuk antrean prioritas', (tester) async {
    await openKyu(tester);
    await tapScrolled(tester, 'Tambahkan ke hafalan');
    expect(find.text('Ada di antrean hafalan'), findsOneWidget);
    expect(await tester.runAsync(() => DriftUserRepository(db).priorityQueue()), ['休']);
  });

  testWidgets('mnemonik tersimpan saat keluar dari detail', (tester) async {
    await openKyu(tester);
    final field = find.widgetWithText(TextField, 'Mnemonik kamu');
    await tester.scrollUntilVisible(field, 200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await tester.enterText(field, 'orang bersandar di pohon');
    await tester.pageBack();
    await settle(tester);
    expect((await tester.runAsync(() => DriftUserRepository(db).note('休')))!.mnemonic, 'orang bersandar di pohon');
  });

  testWidgets('detail 休: Latihan menulis membuka layar latihan', (tester) async {
    await pumpScreen(tester, db, const KanjiDetailScreen('休'));
    await tapScrolled(tester, 'Latihan menulis');
    expect(find.byType(WritingScreen), findsOneWidget);
    expect(find.text('Perhatikan urutan dan arah goresan.'), findsOneWidget);
  });

  testWidgets('detail kanji tanpa data goresan (咖): tanpa tombol Latihan menulis', (tester) async {
    await pumpScreen(tester, db, const KanjiDetailScreen('咖'));
    expect(find.text('Edit arti dan bacaan', skipOffstage: false), findsOneWidget);
    expect(find.text('Latihan menulis', skipOffstage: false), findsNothing);
  });
}
