import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/app/kanji_app.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/presentation/intro/intro_screen.dart';
import 'package:kanji_app/presentation/shell/shell.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() async => db = await openTestDb());
  tearDown(() => db.close());

  Future<void> start(WidgetTester tester, {bool reduceMotion = false}) async {
    registerTestDependencies(db, clock: () => DateTime(2026, 12, 29, 10));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduceMotion);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(const KanjiApp(intro: true));
    await settle(tester); // goresan 字 dimuat dari content.db
  }

  testWidgets('字 ditulis goresan demi goresan, nama app muncul, lalu beranda', (tester) async {
    await start(tester);
    expect(find.byType(IntroScreen), findsOneWidget);
    expect(find.byType(Shell), findsNothing);
    expect(find.text('Belajar Kanji'), findsOneWidget);
    await tester.pump(introDuration);
    await settle(tester);
    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(Shell), findsOneWidget);
  });

  testWidgets('ketuk melewati animasi', (tester) async {
    await start(tester);
    await tester.tap(find.byType(IntroScreen));
    await settle(tester);
    expect(find.byType(Shell), findsOneWidget);
  });

  testWidgets('animasi dikurangi di pengaturan Android: langsung beranda', (tester) async {
    await start(tester, reduceMotion: true);
    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(Shell), findsOneWidget);
  });

  testWidgets('tanpa intro (bawaan, dipakai setelah restore): langsung beranda', (tester) async {
    await pumpApp(tester, db);
    expect(find.byType(IntroScreen), findsNothing);
  });
}
