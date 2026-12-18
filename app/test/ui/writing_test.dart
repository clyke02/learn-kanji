import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/presentation/writing/widgets/stroke_painter.dart';
import 'package:kanji_app/presentation/writing/writing_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

/// Goresan 十 dalam satuan KanjiVG: 1 mendatar, 2 tegak.
const across = [Offset(12, 51), Offset(40, 50), Offset(70, 48), Offset(97, 46)];
const down = [Offset(52, 12), Offset(53, 40), Offset(53, 70), Offset(54, 99)];
const diagonal = [Offset(12, 12), Offset(40, 40), Offset(70, 70), Offset(97, 99)];

void main() {
  late AppDatabase db;
  setUp(() async => db = await openTestDb());
  tearDown(() async => db.close());

  Offset toScreen(WidgetTester tester, Offset kvg) {
    final pad = find.byKey(const Key('writing-pad'));
    return tester.getTopLeft(pad) + kvg * (tester.getSize(pad).width / 109);
  }

  Future<void> draw(WidgetTester tester, List<Offset> kvg) async {
    final g = await tester.startGesture(toScreen(tester, kvg.first));
    for (final p in kvg.skip(1)) {
      await g.moveTo(toScreen(tester, p));
    }
    await g.up();
    await tester.pump();
  }

  StrokePainter painter(WidgetTester tester) =>
      tester.widget<CustomPaint>(find.byKey(const Key('writing-canvas'))).painter! as StrokePainter;

  Future<void> openKosong(WidgetTester tester) async {
    await pumpScreen(tester, db, const WritingScreen('十'));
    await tester.tap(find.text('Kosong'));
    await tester.pump();
    expect(find.text('Tulis dari ingatan.'), findsOneWidget);
    expect(find.text('Goresan 0 dari 2'), findsOneWidget);
  }

  testWidgets('dibuka di langkah Urutan, Mulai menulis pindah ke Jiplak', (tester) async {
    await pumpScreen(tester, db, const WritingScreen('十'));
    expect(find.text('Perhatikan urutan dan arah goresan.'), findsOneWidget);
    expect(find.text('Putar ulang'), findsOneWidget);
    expect(find.bySemanticsLabel('Kotak menulis 十'), findsOneWidget);
    await tester.tap(find.text('Mulai menulis'));
    await tester.pump();
    expect(find.text('Tulis di atas kanji abu-abu.'), findsOneWidget);
    expect(find.text('Goresan 0 dari 2'), findsOneWidget);
  });

  testWidgets('Kosong pada 十: urutan salah, lalu benar sampai selesai', (tester) async {
    await openKosong(tester);
    await draw(tester, down);
    expect(find.text('Itu goresan ke-2. Sekarang goresan ke-1.'), findsOneWidget);
    expect(find.text('Goresan 0 dari 2'), findsOneWidget);
    await draw(tester, across);
    expect(find.text('Goresan 1 dari 2'), findsOneWidget);
    expect(find.textContaining('goresan ke-'), findsNothing);
    await draw(tester, down);
    expect(find.text('Selesai, 1 kali salah.'), findsOneWidget);
    expect(painter(tester).done, 2);
    await tester.tap(find.text('Selesai'));
    await settle(tester);
    expect(find.byType(WritingScreen), findsNothing);
  });

  testWidgets('arah terbalik', (tester) async {
    await openKosong(tester);
    await draw(tester, across.reversed.toList());
    expect(find.text('Arah goresan ke-1 terbalik.'), findsOneWidget);
  });

  testWidgets('dua kali tidak mirip: petunjuk goresan muncul, hilang setelah benar', (tester) async {
    await openKosong(tester);
    await draw(tester, diagonal);
    expect(find.text('Belum pas dengan goresan ke-1. Coba lagi.'), findsOneWidget);
    expect(painter(tester).hint, isNull);
    await draw(tester, diagonal);
    expect(painter(tester).hint, 0);
    await draw(tester, across);
    expect(painter(tester).hint, isNull);
  });

  testWidgets('Ulangi mengosongkan kotak', (tester) async {
    await openKosong(tester);
    await draw(tester, across);
    expect(find.text('Goresan 1 dari 2'), findsOneWidget);
    await tester.tap(find.text('Ulangi'));
    await tester.pump();
    expect(find.text('Goresan 0 dari 2'), findsOneWidget);
    expect(painter(tester).done, 0);
  });

  testWidgets('jari kedua diabaikan, goresan jari pertama tetap dinilai', (tester) async {
    await openKosong(tester);
    final g1 = await tester.startGesture(toScreen(tester, across[0]));
    await g1.moveTo(toScreen(tester, across[1]));
    final g2 = await tester.startGesture(toScreen(tester, down[0]), pointer: 9);
    await g2.moveTo(toScreen(tester, down[3]));
    await g2.up();
    await g1.moveTo(toScreen(tester, across[2]));
    await g1.moveTo(toScreen(tester, across[3]));
    await g1.up();
    await tester.pump();
    expect(find.text('Goresan 1 dari 2'), findsOneWidget);
  });

  testWidgets('gestur dibatalkan sistem: goresan dibuang tanpa pesan', (tester) async {
    await openKosong(tester);
    final g = await tester.startGesture(toScreen(tester, down[0]));
    await g.moveTo(toScreen(tester, down[3]));
    await g.cancel();
    await tester.pump();
    expect(find.text('Goresan 0 dari 2'), findsOneWidget);
    expect(find.textContaining('goresan ke-'), findsNothing);
  });

  testWidgets('Jiplak selesai: Lanjut ke Samar, lalu Lanjut ke Kosong', (tester) async {
    await pumpScreen(tester, db, const WritingScreen('十'));
    await tester.tap(find.text('Mulai menulis'));
    await tester.pump();
    await draw(tester, across);
    await draw(tester, down);
    expect(find.text('Selesai tanpa salah.'), findsOneWidget);
    await tester.tap(find.text('Lanjut ke Samar'));
    await tester.pump();
    expect(find.text('Bayangannya hampir hilang. Tulis dari ingatan.'), findsOneWidget);
    expect(find.text('Goresan 0 dari 2'), findsOneWidget);
    await draw(tester, across);
    await draw(tester, down);
    await tester.tap(find.text('Lanjut ke Kosong'));
    await tester.pump();
    expect(find.text('Tulis dari ingatan.'), findsOneWidget);
  });

  testWidgets('kanji tanpa data goresan: pesan kosong', (tester) async {
    await pumpScreen(tester, db, const WritingScreen('咖'));
    expect(find.text('Urutan goresan untuk kanji ini belum ada.'), findsOneWidget);
  });
}
