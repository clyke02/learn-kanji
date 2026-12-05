import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

class BackupReminder extends StatelessWidget {
  const BackupReminder({super.key, required this.onBackup});

  final VoidCallback onBackup;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(border: Border.all(color: context.kc.line), borderRadius: BorderRadius.circular(6)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Sudah lebih dari 14 hari sejak backup terakhir.', style: context.bodyStyle.copyWith(fontSize: 15)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onBackup, child: const Text('Backup sekarang')),
        ]),
      );
}
