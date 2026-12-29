// Membuat ikon launcher dari GenkoBox (字, Klee One). Jalankan: flutter test tool/make_icons_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/core/theme/theme.dart';
import 'package:kanji_app/core/widgets/genko_box.dart';
import 'package:material_ui/material_ui.dart';

const _res = 'android/app/src/main/res';
const _densities = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};

/// Lapisan depan ikon adaptif: kanvas 108 dp, kotak 46 dp supaya sudutnya tetap di dalam
/// lingkaran aman 66 dp (masker bulat dan layar pembuka Android 12).
Widget _foreground() => const SizedBox.square(
      dimension: 108,
      child: Center(child: GenkoBox('字', size: 46, fontFamily: 'KleeOne')),
    );

/// Ikon lama (Android 7 ke bawah dan layar pembuka sebelum Android 12): kertas bersudut bulat.
Widget _legacy(Color paper) => SizedBox.square(
      dimension: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(10)),
        child: const Center(child: GenkoBox('字', size: 30, fontFamily: 'KleeOne')),
      ),
    );

/// Ikon notifikasi (status bar): Android hanya memakai alfanya, jadi 字 putih di latar transparan, 24 dp.
Widget _notification() => const SizedBox.square(
      dimension: 24,
      child: Center(
        child: Text('字', style: TextStyle(fontFamily: 'KleeOne', fontSize: 21, height: 1, color: Colors.white)),
      ),
    );

Future<void> _write(WidgetTester tester, Widget icon, String name, {String folder = 'mipmap'}) async {
  final key = GlobalKey();
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(Brightness.light),
    home: Material(
      type: MaterialType.transparency, // tanpa ini Text diberi garis bawah kuning (mode debug)
      child: Align(alignment: Alignment.topLeft, child: RepaintBoundary(key: key, child: icon)),
    ),
  ));
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  for (final MapEntry(key: d, value: ratio) in _densities.entries) {
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: ratio);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_res/$folder-$d/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
  }
}

void main() {
  testWidgets('buat ikon', (tester) async {
    await tester.runAsync(() async {
      final font = FontLoader('KleeOne')
        ..addFont(Future.value(ByteData.sublistView(File('assets/fonts/KleeOne-SemiBold.ttf').readAsBytesSync())));
      await font.load();
    });
    final paper = buildTheme(Brightness.light).scaffoldBackgroundColor;
    await _write(tester, _foreground(), 'ic_launcher_foreground');
    await _write(tester, _legacy(paper), 'ic_launcher');
    await _write(tester, _notification(), 'ic_notification', folder: 'drawable');
  });
}
