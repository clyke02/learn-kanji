import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/state_views.dart';
import '../../domain/entities/entities.dart';
import '../kanji_detail/kanji_detail_screen.dart';
import 'dictionary_controller.dart';
import 'widgets/kanji_result_tile.dart';
import '../../core/utils/navigation.dart';

class DictionaryScreen extends GetView<DictionaryController> {
  const DictionaryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: controller.input,
                onChanged: controller.onChanged,
                onSubmitted: (_) => controller.search(),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(labelText: 'Cari kanji, kana, romaji, atau arti'),
              ),
            ),
            Expanded(
              child: Obx(() {
                final r = controller.results.value;
                if (r == null) return const EmptyView('Contoh: 休, やすむ, yasumu, istirahat');
                return AsyncStateView<List<KanjiDetail>>(
                  state: r,
                  errorMessage: 'Pencarian gagal.',
                  onRetry: controller.search,
                  builder: (rows) => rows.isEmpty
                      ? const EmptyView('Tidak ditemukan. Coba romaji atau arti dalam bahasa Inggris.')
                      : ListView.separated(
                          itemCount: rows.length,
                          separatorBuilder: (_, _) => Divider(height: 1, color: context.kc.line),
                          itemBuilder: (_, i) => KanjiResultTile(
                            rows[i],
                            onTap: () => context.push<void>(KanjiDetailScreen(rows[i].literal)),
                          ),
                        ),
                );
              }),
            ),
          ]),
        ),
      );
}
