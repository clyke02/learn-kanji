import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/utils/navigation.dart';
import '../quiz/quiz_screen.dart';

/// Tab Latihan: latihan di luar sesi ulangan. Sekarang satu jenis, lengkapi kalimat.
class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            Text('Latihan', style: context.titleStyle),
            const SizedBox(height: 32),
            Text('Lengkapi kalimat', style: context.labelStyle),
            const SizedBox(height: 4),
            Text(
              'Pilih kata yang hilang dari kalimat. Sampai 10 soal, hanya kalimat yang semua kanjinya '
              'sudah kamu pelajari. Jadwal ulangan tidak berubah.',
              style: context.bodyStyle,
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(onPressed: () => context.push<void>(const QuizScreen()), child: const Text('Mulai')),
            ),
          ]),
        ),
      );
}
