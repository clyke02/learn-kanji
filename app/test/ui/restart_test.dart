import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kanji_app/app/restart.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/presentation/shell/shell.dart';

import '../support/pump_app.dart';
import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  setUp(() async => db = await openTestDb());
  tearDown(() => db.close());

  testWidgets('mulai ulang melepas layar lama sebelum dependensi dibuang', (tester) async {
    await pumpApp(tester, db);
    expect(find.byType(Shell), findsOneWidget);

    final done = resetApp();
    await tester.pump();
    await done;

    expect(Get.isRegistered<AppDatabase>(), isFalse);
    expect(find.byType(Shell), findsNothing, reason: 'layar lama masih terpasang tanpa controller-nya');
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
