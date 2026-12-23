# Romaji Kalimat Contoh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menampilkan satu baris romaji berspasi per kata di bawah setiap kalimat contoh, dengan kata yang dipelajari ditebalkan.

**Architecture:** Pipeline membaca transkripsi furigana Tatoeba, memecah kalimat dengan baris B Tanaka, lalu menyimpan `sentence.romaji` dan rentang kata di romaji (`vocab_sentence.r_start`, `r_len`). App membaca kolom itu ke `ExampleSentence` dan `ExampleSentences` menampilkannya.

**Tech Stack:** Python 3.11 (pytest), Flutter + drift (SQL mentah ke skema `content`).

**Spec:** `docs/superpowers/specs/2026-12-23-romaji-kalimat-design.md`

## Global Constraints

- Partikel: token baris B `は` ditulis `wa`, `へ` ditulis `e`.
- Romaji yang masih memuat kana atau kanji menjadi `NULL`.
- Rentang di romaji memakai satuan UTF-16, sama seperti `start`/`len`.
- Ujian tidak menampilkan romaji. `user.db` tidak berubah.
- Pertahankan akhir baris tiap file (`make_fixtures.py` memakai CRLF).

## Review Focus

- Kalimat dengan kanji non-BMP (𠮟): konversi offset UTF-16 ke indeks Python tidak boleh meleset. Dites di Task 1.
- Bentuk baris B yang tidak ditemukan di kalimat dilewati, dan segmentasi tetap lengkap. Dites di Task 1.
- Kalimat tanpa romaji: app tidak menampilkan baris kosong. Dites di Task 3.

---

### Task 1: `load_furigana`, `romanize`, `romaji_span` di `sentences.py`

**Files:**
- Modify: `pipeline/kanjiapp_pipeline/sentences.py`
- Test: `pipeline/tests/test_sentences.py`

**Interfaces:**
- Produces:
  - `load_furigana(jpn: Path, transcriptions: Path) -> dict[str, str]`: teks kalimat ke transkripsi. Yang
    dicek manusia didahulukan; hanya yang cocok setelah tanda dibuang.
  - `romanize(ja: str, furigana: str | None, words: tuple[ExWord, ...]) -> tuple[str, list[tuple[int, int, int, int]]] | None`:
    romaji dan segmen `(ja_awal, ja_akhir, r_awal, r_akhir)` dalam indeks Python.
  - `romaji_span(ja: str, romaji: str, segs, start: int, n: int) -> tuple[int, int] | None`: masukan
    `start`/`n` UTF-16 di `ja`, keluaran `(r_start, r_len)` UTF-16 di romaji.

- [ ] Test `test_load_furigana_prefers_reviewed_and_matching`: transkripsi yang tidak cocok dibuang, dan yang dicek manusia menang.
- [ ] Test `test_romanize_spaces_words_and_particles`: `彼は帽子を斜めにかぶっていた。` dengan baris B (彼, は, 帽子, を, 斜め, に, 被る{かぶっていた}) menghasilkan `kare wa bōshi o naname ni kabutteita.`
- [ ] Test `test_romanize_gap_and_missing_form`: teks tanpa token menjadi segmen sendiri, dan bentuk yang tidak ditemukan dilewati.
- [ ] Test `test_romanize_none`: tanpa furigana, atau kanji tanpa bacaan, menghasilkan `None`.
- [ ] Test `test_romaji_span`: kata target ditebalkan pada segmennya, termasuk di kalimat dengan 𠮟.
- [ ] Jalankan, pastikan gagal. Implementasikan. Jalankan `cd pipeline && .venv/Scripts/python -m pytest -q tests/test_sentences.py`. Expected: semua lulus.
- [ ] Commit `feat(pipeline): romaji kalimat dari furigana Tatoeba`.

### Task 2: Build `content.db` dengan romaji

**Files:**
- Modify: `pipeline/kanjiapp_pipeline/sources.py` (tambah `jpn_transcriptions.tsv.bz2`), `build_db.py` (skema `sentence.romaji TEXT`, `vocab_sentence.r_start INTEGER, r_len INTEGER`, isi kolom), `report.py` (baris `- Kalimat beromaji: N`)
- Modify: `pipeline/tests/make_fixtures.py` (fixture transkripsi, CRLF)
- Test: `pipeline/tests/test_build.py`

**Interfaces:**
- Consumes: semua fungsi dari Task 1.

- [ ] Perluas `test_build_example_sentences`: `学校を休んだ。` punya romaji `gakkō o yasunda.`, rentang romaji `休む` menunjuk `yasunda`, dan laporan memuat `- Kalimat beromaji: `.
- [ ] Jalankan, pastikan gagal. Implementasikan. Jalankan seluruh suite pipeline. Expected: lulus.
- [ ] Commit `feat(pipeline): simpan romaji kalimat di content.db`.

### Task 3: App menampilkan romaji

**Files:**
- Modify: `app/lib/domain/entities/vocab.dart` (`ExampleSentence.romaji` `String?`, `romajiStart`, `romajiLength`; getter `romajiBefore`/`romajiWord`/`romajiAfter`)
- Modify: `app/lib/data/repositories/drift_content_repository.dart` (kolom baru)
- Modify: `app/lib/presentation/shared/widgets/example_sentences.dart`
- Test: `app/test/data/content_repo_test.dart`, `app/test/ui/example_sentences_test.dart` (baru)

- [ ] Fetch, build, dan app di pipeline supaya `app/assets/content.db` berisi kolom baru.
- [ ] Test repo: kalimat pertama `学校|がっこう` punya romaji tanpa huruf Jepang, dan `romajiWord` diawali `gakkō`.
- [ ] Test widget: romaji tampil di antara kalimat dan terjemahan dengan kata tebal. Kalimat dengan romaji `null` tidak menampilkan baris romaji.
- [ ] Jalankan, pastikan gagal. Implementasikan. Jalankan `flutter test` dan `flutter analyze`. Expected: semua lulus, analyzer bersih.
- [ ] Cek visual lewat golden sementara (folder `test/tmp_render/` dihapus sesudahnya).
- [ ] Commit `feat(app): romaji di bawah kalimat contoh`.
