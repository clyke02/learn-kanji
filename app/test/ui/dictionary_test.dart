import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/database.dart';
import 'package:kanji_app/data/user_repo.dart';
import 'package:kanji_app/ui/dictionary_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  Future<void> tapScrolled(WidgetTester tester, String text) async {
    final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text(text), 200, scrollable: list);
    await tester.tap(find.text(text));
    await settle(tester);
  }

  Future<void> openKyu(WidgetTester tester) async {
    await pumpScreen(tester, db, const DictionaryScreen());
    expect(find.text('Contoh: 休, やすむ, yasumu, istirahat'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'istirahat');
    await settle(tester);
    expect(find.text('休'), findsOneWidget);
    await tester.tap(find.text('休'));
    await settle(tester);
    expect(find.text('istirahat, libur'), findsOneWidget);
    expect(find.text('Bentuk tulisan tangan'), findsOneWidget);
    expect(find.text('Belum dipelajari'), findsOneWidget);
  }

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
    expect(find.text('rehat'), findsOneWidget);
    expect(find.text('diedit'), findsOneWidget);
    await tapScrolled(tester, 'Edit arti dan bacaan');
    await tester.tap(find.text('Kembalikan asli'));
    await settle(tester);
    expect(find.text('istirahat, libur'), findsOneWidget);
    expect(find.text('diedit'), findsNothing);
  });

  testWidgets('Tambahkan ke hafalan masuk antrean prioritas', (tester) async {
    await openKyu(tester);
    await tapScrolled(tester, 'Tambahkan ke hafalan');
    expect(find.text('Ada di antrean hafalan'), findsOneWidget);
    expect(await tester.runAsync(() => UserRepo(db).priorityQueue()), ['休']);
  });

  testWidgets('mnemonik tersimpan saat keluar dari detail', (tester) async {
    await openKyu(tester);
    final field = find.widgetWithText(TextField, 'Mnemonik kamu');
    await tester.scrollUntilVisible(field, 200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await tester.enterText(field, 'orang bersandar di pohon');
    await tester.pageBack();
    await settle(tester);
    expect((await tester.runAsync(() => UserRepo(db).note('休')))!.mnemonic, 'orang bersandar di pohon');
  });
}
