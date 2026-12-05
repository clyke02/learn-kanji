import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/content_repo.dart';
import '../domain/srs.dart';
import '../providers.dart';
import 'kanji_detail_screen.dart';
import 'theme.dart';
import 'widgets/state_views.dart';

class DictionaryScreen extends ConsumerStatefulWidget {
  const DictionaryScreen({super.key});

  @override
  ConsumerState<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends ConsumerState<DictionaryScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  Future<List<KanjiDetail>>? _results;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () => _search(text));
  }

  void _search(String text) {
    setState(() {
      _query = text.trim();
      _results = _query.isEmpty
          ? null
          : ref.read(contentRepoProvider).search(_query, user: ref.read(userRepoProvider));
    });
  }

  Future<void> _open(String literal) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KanjiDetailScreen(literal)));
    if (mounted && _query.isNotEmpty) _search(_query); // status/arti bisa berubah di detail
    refreshAll(ref);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              onSubmitted: _search,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(labelText: 'Cari kanji, kana, romaji, atau arti'),
            ),
          ),
          Expanded(
            child: _results == null
                ? EmptyView('Contoh: 休, やすむ, yasumu, istirahat')
                : FutureBuilder<List<KanjiDetail>>(
                    future: _results,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return ErrorView('Pencarian gagal.', onRetry: () => _search(_query));
                      }
                      if (!snap.hasData) return const LoadingView();
                      final rows = snap.data!;
                      if (rows.isEmpty) {
                        return const EmptyView('Tidak ditemukan. Coba romaji atau arti dalam bahasa Inggris.');
                      }
                      return ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, _) => Divider(height: 1, color: c.line),
                        itemBuilder: (context, i) => _Row(rows[i], onTap: () => _open(rows[i].literal)),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

String statusLabel(KanjiDetail d) {
  final card = d.card;
  if (card == null) return 'belum';
  return Srs.isMastered(card) ? 'dikuasai' : 'dipelajari';
}

class _Row extends StatelessWidget {
  const _Row(this.d, {required this.onTap});

  final KanjiDetail d;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            SizedBox(
              width: 48,
              child: Text(d.literal,
                  style: TextStyle(fontFamily: kanjiFont, fontWeight: FontWeight.w600, fontSize: 28, color: c.ink)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.meaning, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, color: c.ink)),
                Text(d.primaryReadings.map((r) => r.kana).join('、 '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: c.muted, fontFamilyFallback: const [kanjiFont])),
              ]),
            ),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('N${d.level}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink)),
              Text(statusLabel(d), style: TextStyle(fontSize: 12, color: c.muted)),
            ]),
          ]),
        ),
      ),
    );
  }
}
