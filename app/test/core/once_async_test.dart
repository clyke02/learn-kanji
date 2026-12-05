import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/core/utils/once_async.dart';

void main() {
  test('gagal sekali lalu dicoba lagi; setelah berhasil tidak dijalankan ulang', () async {
    var runs = 0;
    final init = OnceAsync(() async {
      runs++;
      if (runs == 1) throw StateError('zona waktu tidak terbaca');
    });
    await expectLater(init(), throwsStateError);
    await init();
    await init();
    expect(runs, 2);
  });

  test('panggilan bersamaan berbagi satu proses', () async {
    var runs = 0;
    final init = OnceAsync(() async => runs++);
    await Future.wait([init(), init()]);
    expect(runs, 1);
  });
}
