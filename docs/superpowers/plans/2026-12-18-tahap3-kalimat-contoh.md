# Kalimat Contoh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tiap kata menampilkan sampai 3 kalimat contoh dari Tanaka Corpus. Kalimat disaring per level, kata yang dimaksud ditandai di kalimat, dan terjemahannya memakai Indonesia kalau ada, Inggris kalau tidak.

**Architecture:**
- Pipeline mem-parse baris A/B Tanaka, menautkan token B ke tabel `vocab`, memilih kalimat per kata, lalu menulis tabel `sentence` dan `vocab_sentence` (dengan offset UTF-16).
- Aplikasi memuat kalimat bersama `VocabDetail`. Widget kecil menampilkannya di detail kata dan di pengenalan kata baru.

**Tech Stack:** Python 3.11 (gzip, bz2, sqlite3), Flutter 3.50, drift (raw SQL ke skema `content`), GetX.

**Spec:** `docs/superpowers/specs/2026-12-18-tahap3-kalimat-contoh-design.md`

## Global Constraints

- Sumber tersimpan di `data/raw/` dengan nama dan URL berikut:
  - `examples.utf.gz`: `http://ftp.edrdg.org/pub/Nihongo/examples.utf.gz`
  - `jpn_sentences.tsv.bz2`: `https://downloads.tatoeba.org/exports/per_language/jpn/jpn_sentences.tsv.bz2`
  - `ind_sentences.tsv.bz2`: `https://downloads.tatoeba.org/exports/per_language/ind/ind_sentences.tsv.bz2`
  - `jpn-ind_links.tsv.bz2`: `https://downloads.tatoeba.org/exports/per_language/jpn/jpn-ind_links.tsv.bz2`
- Angka dari spec: kalimat 6–40 karakter tanpa huruf Latin; maksimal 3 per kata; panjang ideal 18; level kalimat 0–6 sesuai spec 2.3.
- Offset `start`/`len` dalam satuan UTF-16.
- Teks UI: "Contoh kalimat" (`mutedStyle` 14, seperti "Contoh kosakata"). Kata yang ditandai memakai w600.
- Atribusi di Tentang: "Tanaka Corpus dan Tatoeba", "Tatoeba dan kontributornya, lisensi CC BY 2.0 FR. Sumber kalimat contoh dan terjemahannya."
- Teks dan komentar dalam bahasa Indonesia. Layar sekitar 100 baris atau kurang.
- Pertahankan line ending tiap file.
- Tanpa trailer `Co-Authored-By`. Tidak push, tidak merge.

## Review Focus

1. Kanji di luar BMP (mis. 𠮟) sebelum kata yang ditandai: offset UTF-16 harus menunjuk bentuk yang benar di Dart. Test: Task 1 (pipeline) dan Task 3 (`substring` di Dart pada data asli).
2. Bentuk yang muncul dua kali dalam satu kalimat: yang ditandai adalah kemunculan pertama, dan tidak crash. Test: Task 1.
3. Satu token B yang cocok ke beberapa kata (homograf tanpa bacaan): kalimat hanya masuk ke satu kata yang dipilih menurut aturan spec. Test: Task 1.
4. Kata yang kalimatnya cuma sedikit lebih sulit: tetap mendapat kalimat (lapis kedua), tapi tidak pernah kalimat berkanji di luar jalur. Test: Task 1 dan pemeriksaan build.
5. Terjemahan sangat panjang di layar kecil: tidak overflow. Test: Task 4, `layout_test` dengan kata yang kalimatnya terpanjang.

---

### Task 1: Pipeline, parser dan pemilih kalimat

**Files:**
- Create: `pipeline/kanjiapp_pipeline/sentences.py`
- Test: `pipeline/tests/test_sentences.py`

**Interfaces:**
- Produces:
  ```python
  @dataclass(frozen=True)
  class ExWord: headword: str; reading: str | None; form: str; good: bool
  @dataclass(frozen=True)
  class Example: ja: str; en: str; words: tuple[ExWord, ...]
  def parse_examples(path: Path) -> list[Example]            # token "(#...)" dan token rusak dilewati
  def load_ind(jpn: Path, ind: Path, links: Path) -> dict[str, str]  # teks Jepang -> terjemahan Indonesia pertama (ID ind terkecil)
  def sentence_level(ja: str, kanji_level: dict[str, int]) -> int    # 6 tanpa kanji; kanji tak dikenal = 0
  def utf16_span(ja: str, form: str) -> tuple[int, int] | None       # kemunculan pertama
  @dataclass(frozen=True)
  class VocabRow: id: str; written: str; readings: tuple[str, ...]; level: int; in_path: bool; jlpt: bool
  def pick_sentences(examples: list[Example], vocab: list[VocabRow], kanji_level: dict[str, int],
                     ind: dict[str, str], per_word: int = 3
                     ) -> tuple[list[tuple[str, str, str | None]], dict[str, list[tuple[int, int, int]]]]
  # -> (kalimat terpakai [(ja, en, ind)] berurutan korpus; vocab_id -> [(indeks kalimat 0-based, start, len)] urut rank)
  ```

- [ ] **Step 1: Write the failing tests** (`test_sentences.py`)

- **`parse_examples`:**
  - Baris `A: 彼は休んだ。\tHe rested.#ID=1_2` dengan `B: 彼(かれ)[01] は 休む{休んだ}~ が(#2028930)` menghasilkan `ExWord('彼','かれ','彼',False)`, `ExWord('は',None,'は',False)`, dan `ExWord('休む',None,'休んだ',True)`.
  - Token `が(#…)` dilewati.
- **`load_ind`:** dua link ke kalimat Jepang yang sama memakai ID ind terkecil. Link yang ID-nya tidak ada di file dilewati.
- **`sentence_level`:** `'休む'`→5 (休 N5), `'すみません'`→6, `'凪だ'`→1, dan kalimat berisi kanji level 0 atau kanji tak dikenal → 0.
- **`utf16_span`:**
  - `utf16_span('𠮟る人が叱る', '叱る') == (6, 2)`. Karakter 𠮟 bernilai 2 unit, dan "叱る" pertama ada di indeks karakter 5.
  - `utf16_span('abc', 'x') is None`.
- **`pick_sentences`** (kosakata dan level sintetis):
  - Kata N5 mendapat kalimat setara level lebih dulu, baru kalimat N4.
  - Kalimat berkanji level 0 tidak pernah dipakai untuk kata jalur, tapi boleh untuk kata level 0.
  - Kalimat bertanda `~` mengalahkan kalimat tanpa tanda di lapis yang sama.
  - Kalimat yang punya terjemahan Indonesia didahulukan.
  - Maksimal 3 kalimat per kata, dan kalimat yang sama tidak masuk dua kali.
  - Kalimat 5 karakter atau berisi huruf Latin dibuang.
  - Homograf tanpa bacaan masuk ke kata jalur, bukan kata JMdict.
  - Bentuk yang muncul dua kali: offset kemunculan pertama.
  - Daftar kalimat hanya berisi kalimat yang terpakai, berurutan korpus.

- [ ] **Step 2: Run to verify they fail**

Run: `cd pipeline && .venv/Scripts/python -m pytest tests/test_sentences.py -q`
Expected: FAIL (`ModuleNotFoundError`)

- [ ] **Step 3: Implement `sentences.py`**

- **Token B:** regex `^([^(\[{~]+)(?:\(([^)]+)\))?(?:\[(\d+)\])?(?:\{([^}]+)\})?(~)?$`. Token yang mengandung `(#` dilewati.
- **Kunci urutan per kata:** `(lapis, not good, ind is None, -level, abs(len-18), urutan korpus)`.
- **Lapis:** `0` kalau level kalimat ≥ level kata, `1` kalau tidak.

- [ ] **Step 4: Run to verify they pass**

Run: `cd pipeline && .venv/Scripts/python -m pytest tests/test_sentences.py -q`
Expected: PASS

- [ ] **Step 5: Commit**

`git commit -m "feat(pipeline): parser Tanaka Corpus dan pemilih kalimat contoh per level"`

### Task 2: Pipeline, tabel, pemeriksaan, laporan, font

**Files:**
- Modify:
  - `pipeline/kanjiapp_pipeline/sources.py`
  - `build_db.py` (skema, `PipelineData.examples_raw`/`ind`, `_write`)
  - `checks.py`
  - `report.py`
  - `fonts.py` (CRLF): `charset` ditambah `SELECT ja FROM sentence`
- Modify (fixture): `pipeline/tests/make_fixtures.py` (CRLF). `write_all` menulis:
  - `examples.utf.gz` dengan kalimat untuk `休む|やすむ`, `体|からだ`, dan `本`, termasuk kalimat yang memuat 「」;
  - tiga file Tatoeba bz2, dengan satu terjemahan Indonesia.
- Test:
  - `pipeline/tests/test_build.py`
  - `pipeline/tests/test_fonts.py`

**Interfaces:**
- Consumes: semua fungsi Task 1.
- Produces:
  - Tabel `sentence(id, ja, en, ind)` dan `vocab_sentence(vocab_id, rank, sentence_id, start, len)` sesuai spec 2.4.
  - `id` dan `rank` mulai dari 1.

- [ ] **Step 1: Write the failing tests**

- **Build fixture:**
  - `vocab_sentence` untuk `休む|やすむ` berisi kalimat yang ditandai `休んだ`, dengan `ja[start:start+len]` (UTF-16) == `休んだ`.
  - Kalimat yang punya terjemahan Indonesia tersimpan dengan `ind`.
  - Laporan memuat baris `- Kata jalur dengan kalimat: ` dan `- Kalimat: `.
- **Pemeriksaan:**
  - `UPDATE vocab_sentence SET start = 99` menghasilkan pelanggaran `{vocab_id}: posisi kata di kalimat {sid} tidak sah`.
  - Menautkan kalimat berkanji level 0 ke kata jalur menghasilkan pelanggaran `…: kalimat {sid} memuat kanji di luar jalur`.
- **Font:** `charset` memuat `「`.

- [ ] **Step 2: Run to verify they fail**

Run: `cd pipeline && .venv/Scripts/python -m pytest -q`
Expected: FAIL pada test baru

- [ ] **Step 3: Implement**

Pemeriksaan offset di Python, pada UTF-16 kalimat:
- `len > 0` dan `start + len` tidak melebihi panjang kalimat.
- Batas awal dan akhir tidak memotong pasangan surrogate, yang terjadi kalau satuan offset salah.

Kebenaran bentuk kata diuji di Task 1 (`utf16_span`) dan Task 3 (Dart `substring` pada data asli).

- [ ] **Step 4: Full pipeline suite**

Run: `cd pipeline && .venv/Scripts/python -m pytest -q`
Expected: semua lulus

- [ ] **Step 5: Real build**

Run: `cd pipeline && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline build && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline fonts && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline app`
Expected:
- 0 pelanggaran.
- Laporan: kata jalur dengan kalimat sekitar 3.735, dan kalimat Indonesia lebih dari 0.

- [ ] **Step 6: Commit**

`git commit -m "feat(pipeline): tabel kalimat contoh dari Tanaka Corpus, diperiksa dan masuk subset font"`

### Task 3: App, data kalimat

**Files:**
- Modify:
  - `app/lib/domain/entities/vocab.dart` (`ExampleSentence`, `VocabDetail.sentences`)
  - `app/lib/data/repositories/drift_content_repository.dart` (CRLF): query di `vocab()`
- Test: `app/test/data/content_repo_test.dart`

**Interfaces:**
- Produces:
  ```dart
  class ExampleSentence {
    const ExampleSentence({required this.ja, required this.translation, required this.start, required this.length});
    final String ja, translation; // translation = ind ?? en
    final int start, length;      // UTF-16
    String get before; String get word; String get after;
  }
  // VocabDetail: final List<ExampleSentence> sentences; (named, default const [])
  ```

- [ ] **Step 1: Write the failing tests**

Data `content.db` asli:
- `vocab('休む|やすむ')` punya 1–3 kalimat, dan `s.word` diawali `休`.
- Untuk setiap kata N5 di 20 kata jalur pertama yang punya kalimat, kalimat pertamanya tidak memuat kanji berlevel 1–4. Kanji-kanji itu diambil dari `content.kanji`.
- Kata tanpa kalimat (dicari dengan kueri di test) menghasilkan `sentences` kosong.
- Untuk semua baris `vocab_sentence`, `ja.substring(start, start + len)` di Dart tidak melempar dan tidak kosong. Ini mengecek offset UTF-16 terhadap data asli.

- [ ] **Step 2: Run, verify fail**

Run: `cd app && flutter test test/data/content_repo_test.dart`
Expected: FAIL

- [ ] **Step 3: Implement**

`SELECT s.ja, coalesce(s.ind, s.en) AS tr, vs.start, vs.len FROM content.vocab_sentence vs JOIN content.sentence s ON s.id = vs.sentence_id WHERE vs.vocab_id = ? ORDER BY vs.rank`

- [ ] **Step 4: Run, verify pass**, lalu `flutter analyze`.

- [ ] **Step 5: Commit**

`git commit -m "feat(app): kalimat contoh dimuat bersama detail kata"`

### Task 4: App, tampilan

**Files:**
- Create: `app/lib/presentation/shared/widgets/example_sentences.dart`
- Modify:
  - `app/lib/presentation/vocab_detail/vocab_detail_screen.dart`
  - `app/lib/presentation/session/widgets/vocab_lesson_view.dart`
  - `app/lib/presentation/about/about_screen.dart` (CRLF)
- Test:
  - `app/test/ui/vocab_detail_test.dart`
  - `app/test/ui/session_screen_test.dart`
  - `app/test/ui/home_screen_test.dart`
  - `app/test/ui/layout_test.dart` (CRLF)

**Interfaces:**
- Consumes: `ExampleSentence`, `VocabDetail.sentences` (Task 3).
- Produces: `ExampleSentences(List<ExampleSentence> sentences, {bool showTitle = true})`.

- [ ] **Step 1: Write the failing tests**

- **Detail `休む|やすむ`:**
  - Teks `Contoh kalimat` ada.
  - Ada `RichText` yang memuat kalimat pertama, dengan span w600 berisi bentuk kata.
  - Terjemahannya tampil.
- **Detail kata tanpa kalimat:** tanpa `Contoh kalimat`.
- **Pengenalan kata baru** (`一|いち`, yang memang dipelajari di sesi test yang ada): satu kalimat tampil, tanpa judul.
- **Tentang:** memuat `Tanaka Corpus dan Tatoeba`.
- **Layout kecil:** detail kata yang terjemahan kalimatnya terpanjang di antara kata jalur (dicari di test), terang dan gelap, digulir sampai akhir, tanpa overflow.

- [ ] **Step 2: Run, verify fail**

- [ ] **Step 3: Implement**

`ExampleSentences` terdiri dari `Column`: judul opsional, lalu per kalimat `Text.rich` (before, word w600, after; gaya `bodyStyle`) dan terjemahan (`mutedStyle`), dengan jarak 12.

- [ ] **Step 4: Full suite** `cd app && flutter test && flutter analyze`

Expected: semua lulus, `No issues found!`

- [ ] **Step 5: Commit**

`git commit -m "feat(app): kalimat contoh di detail kata dan pengenalan kata baru, atribusi Tatoeba"`

### Task 5: Gate antislop dan APK

- [ ] **Step 1:** Render visual sementara (golden, dihapus setelahnya) untuk detail kata dan pengenalan kata, terang dan gelap, dengan font asli. Periksa dan catat temuan di `anti-slop/gate-app-tahap3-bagian4.md` (LF).
- [ ] **Step 2:** `cd app && flutter build apk --release`. Catat ukuran APK.
- [ ] **Step 3:** Commit `docs: gate antislop tahap 3 bagian 4`.
