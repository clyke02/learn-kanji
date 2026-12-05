import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/content_repo.dart';
import '../data/user_repo.dart';
import '../domain/models.dart';
import '../domain/srs.dart';
import '../providers.dart';
import 'theme.dart';
import 'widgets/genko_box.dart';
import 'widgets/kanji_answer.dart';
import 'widgets/state_views.dart';

class KanjiDetailScreen extends ConsumerWidget {
  const KanjiDetailScreen(this.literal, {super.key});

  final String literal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(detailProvider(literal));
    return Scaffold(
      appBar: AppBar(title: Text(literal, style: const TextStyle(fontFamily: kanjiFont))),
      body: data.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView('Detail kanji gagal dimuat.', onRetry: () => ref.invalidate(detailProvider(literal))),
        data: (x) => x.detail == null
            ? const EmptyView('Kanji ini tidak ada di data aplikasi.')
            : _Detail(x.detail!, queued: x.queued),
      ),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail(this.d, {required this.queued});

  final KanjiDetail d;
  final bool queued;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  late final _mnemonic = TextEditingController(text: widget.d.note?.mnemonic ?? '');
  final _mnemonicFocus = FocusNode();
  late final UserRepo _user;

  @override
  void initState() {
    super.initState();
    _user = ref.read(userRepoProvider); // dipakai juga dari dispose, saat ref tidak boleh lagi dipakai
    _mnemonicFocus.addListener(() {
      if (!_mnemonicFocus.hasFocus) _saveMnemonic();
    });
  }

  @override
  void dispose() {
    _saveMnemonic();
    _mnemonic.dispose();
    _mnemonicFocus.dispose();
    super.dispose();
  }

  KanjiDetail get d => widget.d;

  Future<void> _saveNote(KanjiNote n) async {
    await ref.read(userRepoProvider).saveNote(n);
    ref.invalidate(detailProvider(d.literal));
  }

  void _saveMnemonic() {
    final text = _mnemonic.text.trim();
    if (text == (d.note?.mnemonic ?? '')) return;
    _user.saveNote(KanjiNote(
          literal: d.literal,
          mnemonic: text.isEmpty ? null : text,
          meaningOverride: d.note?.meaningOverride,
          readingOverride: d.note?.readingOverride,
        ));
  }

  Future<void> _edit() async {
    final shown = d.primaryReadings.map((r) => r.kana).join('、');
    final result = await showDialog<_EditResult>(
      context: context,
      builder: (_) => _EditDialog(meaning: d.meaning, reading: shown),
    );
    if (result == null) return;
    if (result.reset) {
      await _saveNote(KanjiNote(literal: d.literal, mnemonic: d.note?.mnemonic));
      return;
    }
    final m = result.meaning, r = result.reading;
    await _saveNote(KanjiNote(
      literal: d.literal,
      mnemonic: d.note?.mnemonic,
      // Teks yang tidak diubah mempertahankan keadaan sebelumnya; kosong berarti kembali ke asli.
      meaningOverride: m == d.meaning ? d.note?.meaningOverride : (m.isEmpty ? null : m),
      readingOverride: r == shown ? d.note?.readingOverride : (r.isEmpty ? null : r),
    ));
  }

  Future<void> _enqueue() async {
    await ref.read(userRepoProvider).enqueuePriority(d.literal);
    ref.invalidate(detailProvider(d.literal));
  }

  String _status(DateTime now) {
    final card = d.card;
    if (card == null) return 'Belum dipelajari';
    if (Srs.isMastered(card)) return 'Dikuasai';
    final left = card.card.due.difference(now.toUtc());
    return left <= Duration.zero ? 'Sedang dipelajari · jatuh tempo' : 'Sedang dipelajari · berikutnya ${formatInterval(left)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final romaji = ref.watch(settingsProvider).value?.romaji ?? true;
    final now = ref.watch(clockProvider)();
    final muted = TextStyle(fontSize: 14, color: c.muted);
    final others = d.otherReadings;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          GenkoBox(d.literal, size: 140),
          const SizedBox(width: 20),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GenkoBox(d.literal, size: 64, fontFamily: handFont),
            const SizedBox(height: 6),
            Text('Bentuk tulisan tangan', style: TextStyle(fontSize: 12, color: c.muted)),
          ]),
        ]),
        const SizedBox(height: 12),
        Text('N${d.level} · ${d.strokes} coretan', style: muted),
        const SizedBox(height: 16),
        KanjiAnswer(d, romaji: romaji),
        if (d.edited) ...[
          const SizedBox(height: 6),
          Text('diedit', style: TextStyle(fontSize: 12, color: c.muted, fontStyle: FontStyle.italic)),
        ],
        if (others.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Bacaan lain', style: TextStyle(fontSize: 15, color: c.ink)),
              childrenPadding: const EdgeInsets.only(bottom: 8),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final r in others)
                  Text('${r.kind.toUpperCase()}  ${r.kana}${romaji && r.romaji.isNotEmpty ? ' ${r.romaji}' : ''}',
                      style: TextStyle(fontSize: 15, color: c.ink, fontFamilyFallback: const [kanjiFont])),
              ],
            ),
          ),
        if (d.similar.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Mirip', style: muted),
          Wrap(spacing: 4, children: [
            for (final s in d.similar)
              TextButton(
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => KanjiDetailScreen(s))),
                child: Text(s, style: const TextStyle(fontFamily: kanjiFont, fontSize: 24)),
              ),
          ]),
        ],
        const SizedBox(height: 16),
        Text(_status(now), style: TextStyle(fontSize: 15, color: c.ink)),
        const SizedBox(height: 20),
        TextField(
          controller: _mnemonic,
          focusNode: _mnemonicFocus,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (_) => _saveMnemonic(),
          decoration: const InputDecoration(labelText: 'Mnemonik kamu'),
        ),
        const SizedBox(height: 20),
        OutlinedButton(onPressed: _edit, child: const Text('Edit arti dan bacaan')),
        if (d.card == null) ...[
          const SizedBox(height: 8),
          if (widget.queued)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text('Ada di antrean hafalan', textAlign: TextAlign.center, style: muted),
            )
          else
            FilledButton(onPressed: _enqueue, child: const Text('Tambahkan ke hafalan')),
        ],
      ],
    );
  }
}

typedef _EditResult = ({bool reset, String meaning, String reading});

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.meaning, required this.reading});

  final String meaning, reading;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _meaning = TextEditingController(text: widget.meaning);
  late final _reading = TextEditingController(text: widget.reading);

  @override
  void dispose() {
    _meaning.dispose();
    _reading.dispose();
    super.dispose();
  }

  void _close(bool reset) =>
      Navigator.pop<_EditResult>(context, (reset: reset, meaning: _meaning.text.trim(), reading: _reading.text.trim()));

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Edit arti dan bacaan'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: _meaning, decoration: const InputDecoration(labelText: 'Arti')),
            const SizedBox(height: 12),
            TextField(
              controller: _reading,
              decoration: const InputDecoration(labelText: 'Bacaan utama', helperText: 'Pisahkan dengan koma'),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => _close(true), child: const Text('Kembalikan asli')),
          TextButton(onPressed: () => _close(false), child: const Text('Simpan')),
        ],
      );
}
