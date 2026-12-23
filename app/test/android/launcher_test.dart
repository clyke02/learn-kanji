import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nama dan ikon app (dibuat oleh tool/make_icons_test.dart). ID paket tidak boleh berubah,
/// supaya APK baru tetap bisa dipasang menimpa yang lama.
void main() {
  const res = 'android/app/src/main/res';
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('nama app Belajar Kanji, ID paket tetap', () {
    expect(manifest, contains('android:label="Belajar Kanji"'));
    expect(File('android/app/build.gradle.kts').readAsStringSync(), contains('applicationId = "dev.kanjiapp.kanji_app"'));
  });

  test('ikon adaptif dan PNG di setiap kepadatan layar', () {
    final adaptive = File('$res/mipmap-anydpi-v26/ic_launcher.xml').readAsStringSync();
    expect(adaptive, contains('@mipmap/ic_launcher_foreground'));
    expect(adaptive, contains('@color/ic_launcher_background'));
    for (final d in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
      for (final f in ['ic_launcher.png', 'ic_launcher_foreground.png']) {
        expect(File('$res/mipmap-$d/$f').existsSync(), isTrue, reason: '$d/$f');
      }
    }
  });

  test('layar pembuka memakai ikon app dan warna kertas', () {
    for (final d in ['drawable', 'drawable-v21', 'drawable-night-v21']) {
      expect(File('$res/$d/launch_background.xml').readAsStringSync(), contains('@mipmap/ic_launcher'));
    }
    expect(File('$res/values-v31/styles.xml').readAsStringSync(), contains('windowSplashScreenBackground'));
    expect(File('$res/values-night-v31/styles.xml').readAsStringSync(), contains('windowSplashScreenBackground'));
  });
}
