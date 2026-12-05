# Pipeline Data Tahap 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (Rizky memilih satu agent yang berganti peran, tanpa subagent). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Script Python yang menghasilkan `build/content.db` (979 kanji N5–N2 + kosakata tanos belum diterjemahkan, siap untuk tahap 2), font yang sudah di-subset, dan arti Indonesia untuk semua kanji dan komponen.

**Architecture:** Paket Python `kanjiapp_pipeline` di `pipeline/`. Sumber mentah diunduh ke `data/raw/` (di-ignore), diparse jadi dataclass, diolah (bacaan utama, urutan belajar, kanji mirip), lalu ditulis ke SQLite dengan indeks FTS5. Terjemahan mengalir lewat file JSON di `data/translations/`. Pemeriksaan wajib menggagalkan build.

**Tech Stack:** Python 3.11 (stdlib `sqlite3`, `xml.etree`, `csv`, `gzip`, `zipfile`, `urllib`), `fonttools` (subset + instancer), `pytest`.

**Spec:** `docs/superpowers/specs/2026-12-05-kanji-app-design.md` (bagian 6, 7.1, 10.3).

## Global Constraints

- Python 3.11. Dependensi hanya `fonttools` dan `pytest` (`pipeline/requirements.txt`), dipasang di venv `pipeline/.venv`.
- Semua perintah Python dijalankan dengan `-X utf8` (konsol Windows memakai cp1252 dan akan gagal mencetak kanji).
- Sumber:
  - KANJIDIC2: `http://ftp.edrdg.org/pub/Nihongo/kanjidic2.xml.gz`
  - KRADFILE: `http://ftp.edrdg.org/pub/Nihongo/kradzip.zip` (file `kradfile`, encoding EUC-JP)
  - Level kanji: `https://raw.githubusercontent.com/davidluzgouveia/kanji-data/master/kanji.json`. Yang boleh dibaca **hanya** field `jlpt_new`. Field `wk_*` adalah data WaniKani berhak cipta (anti-goal) dan tidak boleh dibaca atau disimpan.
  - Kosakata: `https://raw.githubusercontent.com/jamsinclair/open-anki-jlpt-decks/main/src/n{5,4,3,2}.csv` (kolom `expression,reading,meaning,tags,guid`, level = nomor file).
- Level disimpan sebagai int 5, 4, 3, 2. **Lebih mudah = angka lebih besar.** "Level kata ≤ level aktif" di spec berarti `vocab.level >= active_level`.
- On'yomi katakana, kun'yomi hiragana (dengan `.` okurigana dan `-` imbuhan dari KANJIDIC2). Romaji: Hepburn termodifikasi, vokal panjang dengan makron (`kyū`), `n'` sebelum vokal/y.
- ID terjemahan diberi namespace: `kanji:休`, `component:亻`, `vocab:大人|おとな`. ID kosakata di DB: `大人|おとな`.
- Teks arti tidak boleh mengandung tanda pisah panjang (U+2014).
- Keluaran build masuk `build/` (di-ignore). `data/translations/todo/` di-ignore. `data/translations/id/` dan `glossary.md` di-commit.

## Review Focus

1. **Baris kosakata kotor** (`足; 脚`, `～円`, `けっこん (する)`, `いい; よい`): tidak boleh menghasilkan ID yang berisi `; `, ` (`, atau spasi. Kata yang tidak mengandung kanji dibuang. Dites di Task 2.
2. **Kosakata jukujikun** (大人 おとな, 今日 きょう): penjajaran bacaan gagal dengan tenang (tidak crash), dan tidak memberi kredit bacaan utama yang salah. Dites di Task 3.
3. **File terjemahan rusak** (JSON tidak valid, ID ganda, ID tidak dikenal, arti kosong, ada em dash): build gagal dengan pesan yang menyebut nama file dan ID. Dites di Task 5.
4. **Build ulang harus stabil**: dua kali build dari input yang sama menghasilkan `learn_order` dan ID kosakata yang identik, karena `user.db` bergantung padanya. Dites di Task 6.
5. **Kanji di daftar level yang tidak ada di KANJIDIC2**, atau kanji tanpa bacaan/arti: tercatat di laporan dan menggagalkan pemeriksaan, bukan hilang diam-diam. Dites di Task 6.

---

### Task 1: Kerangka proyek + utilitas kana/romaji

**Files:**
- Create: `pipeline/requirements.txt`, `pipeline/pyproject.toml` (hanya `[tool.pytest.ini_options] testpaths=["tests"]`), `pipeline/kanjiapp_pipeline/__init__.py`, `pipeline/kanjiapp_pipeline/kana.py`
- Modify: `.gitignore` (tambah `data/raw/`, `build/`, `pipeline/.venv/`, `data/translations/todo/`, `__pycache__/`, `.pytest_cache/`)
- Test: `pipeline/tests/test_kana.py`

**Interfaces:**
- Produces: `kata_to_hira(s: str) -> str`, `hira_to_kata(s: str) -> str`, `to_romaji(kana: str) -> str` (menerima hiragana/katakana; `.` dan `-` diteruskan apa adanya), `has_kanji(s: str) -> bool` (U+4E00–U+9FFF atau 々)

- [ ] **Step 1: Buat venv dan pasang dependensi**

Run: `python -m venv pipeline/.venv && pipeline/.venv/Scripts/python -m pip install fonttools pytest` lalu tulis versi terpasang ke `requirements.txt` dengan `pip freeze | grep -iE "fonttools|pytest"`.
Expected: dua baris `fonttools==…`, `pytest==…`.

- [ ] **Step 2: Tulis test yang gagal**

```python
import pytest
from kanjiapp_pipeline.kana import kata_to_hira, hira_to_kata, to_romaji, has_kanji

@pytest.mark.parametrize("kana,romaji", [
    ("きゅう", "kyū"), ("キュウ", "kyū"), ("がっこう", "gakkō"),
    ("しんぶん", "shinbun"), ("ほんや", "hon'ya"), ("まっちゃ", "matcha"),
    ("とうきょう", "tōkyō"), ("おおきい", "ōkii"), ("ちいさい", "chiisai"),
    ("せんせい", "sensei"), ("コーヒー", "kōhī"), ("やす.む", "yasu.mu"),
    ("-じゅう", "-jū"), ("ふじ", "fuji"), ("ちゃ", "cha"), ("しゅっぱつ", "shuppatsu"),
])
def test_to_romaji(kana, romaji):
    assert to_romaji(kana) == romaji

def test_kana_conversion():
    assert kata_to_hira("キュウ") == "きゅう"
    assert hira_to_kata("やす") == "ヤス"

def test_has_kanji():
    assert has_kanji("休む") and has_kanji("々") and not has_kanji("いい")
```

- [ ] **Step 3: Jalankan, pastikan gagal**

Run: `cd pipeline && .venv/Scripts/python -X utf8 -m pytest tests/test_kana.py -q`
Expected: FAIL (ModuleNotFoundError).

- [ ] **Step 4: Implementasi `kana.py`**

Tabel kana → romaji untuk digraf (`きゃ`=kya, `しゃ`=sha, `ちゃ`=cha, `じゃ`=ja, `ふ`=fu, `つ`=tsu, `ぢ`=ji, `づ`=zu, `を`=o). Aturan: `っ` menggandakan konsonan berikutnya (`っち` → `tch`); `ん` → `n'` sebelum vokal/y; vokal panjang `おう`/`おお` → `ō`, `うう` → `ū`, `ー` → makron vokal sebelumnya (`ā ī ū ē ō`); `えい` dan `いい` tetap.

- [ ] **Step 5: Jalankan test, pastikan lolos**, lalu **Commit** `feat(pipeline): scaffold and kana/romaji utils`.

---

### Task 2: Unduh dan parse sumber

**Files:**
- Create: `pipeline/kanjiapp_pipeline/sources.py`, `kanjidic.py`, `krad.py`, `levels.py`, `vocab.py`
- Test: `pipeline/tests/test_parsers.py`, fixture kecil di `pipeline/tests/fixtures/` (`kanjidic2_mini.xml.gz` berisi 休, 木, 体, 本, 学, 校, 時, 大, 人; `kradfile_mini.zip` berisi baris yang sama dalam EUC-JP; `kanji_mini.json`; `n5_mini.csv`, `n4_mini.csv`). Fixture dibuat oleh test helper `tests/make_fixtures.py` dari string inline, bukan disalin dari data asli.

**Interfaces:**
- Produces:
  - `sources.fetch_all(raw_dir: Path, force: bool = False) -> None`. Menyimpan `kanjidic2.xml.gz`, `kradzip.zip`, `kanji.json`, `n5.csv`…`n2.csv` ke `raw_dir`, dan melewati file yang sudah ada.
  - `@dataclass(frozen=True) KanjiInfo(literal: str, strokes: int, freq: int | None, grade: int | None, meanings_en: tuple[str, ...], on: tuple[str, ...], kun: tuple[str, ...])`
  - `kanjidic.parse_kanjidic(path: Path) -> dict[str, KanjiInfo]`. Memakai `<meaning>` tanpa atribut `m_lang`, `<reading r_type="ja_on">` dan `"ja_kun"`, serta `stroke_count` pertama. `<nanori>` diabaikan.
  - `krad.parse_kradfile(zip_path: Path) -> dict[str, tuple[str, ...]]`. Membaca file `kradfile` dari zip dengan EUC-JP, format baris `休 : 化 木`, dan melewati baris `#`.
  - `krad.display_component(c: str) -> str` dan `krad.RADICAL_NAMES_EN: dict[str, str]` (kunci = bentuk tampil)
  - `levels.parse_kanji_levels(path: Path) -> dict[str, int]`. Hanya `jlpt_new ∈ {5,4,3,2}`.
  - `@dataclass(frozen=True) Vocab(id: str, written: str, reading: str, level: int, meaning_en: str, variants: str)`
  - `vocab.parse_vocab(paths: dict[int, Path]) -> list[Vocab]`

Tabel bentuk tampil di `krad.py` (KRADFILE memakai kanji pengganti untuk radikal):

```python
RADICAL_DISPLAY = {"化": "亻", "个": "人", "并": "丷", "刈": "刂", "込": "辶", "尚": "⺌",
    "忙": "忄", "扎": "扌", "汁": "氵", "犯": "犭", "艾": "艹", "邦": "阝", "阡": "阝",
    "老": "耂", "杰": "灬", "礼": "礻", "疔": "疒", "初": "衤", "買": "罒", "禹": "禸"}
RADICAL_NAMES_EN = {"亻": "person", "丷": "horns", "刂": "knife", "辶": "road, movement",
    "⺌": "small", "忄": "heart", "扌": "hand", "氵": "water", "犭": "beast", "艹": "grass",
    "阝": "village, hill", "耂": "old", "灬": "fire", "礻": "altar, spirit", "疒": "sickness",
    "衤": "clothing", "罒": "net", "禸": "track"}
```

Aturan pembersihan kosakata (urut):
1. Hapus teks dalam kurung beserta spasinya: `けっこん (する)` → `けっこん`.
2. Pecah `written` dan `reading` dengan `; `. Ambil varian pertama dari masing-masing sebagai bentuk utama. Varian sisanya digabung ke `variants` dengan `"; "`.
3. `～` (U+FF5E) dan `〜` (U+301C) dibiarkan di `written` dan `reading`.
4. Buang baris yang `written` utamanya tidak `has_kanji`.
5. `id = f"{written}|{reading}"`. Kalau ID yang sama muncul di beberapa level, simpan level terbesar (paling mudah).

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_parse_kanjidic(fixtures):
    k = parse_kanjidic(fixtures / "kanjidic2_mini.xml.gz")["休"]
    assert k.strokes == 6 and k.freq == 642
    assert "rest" in k.meanings_en and k.on == ("キュウ",) and "やす.む" in k.kun

def test_parse_kradfile(fixtures):
    r = parse_kradfile(fixtures / "kradfile_mini.zip")
    assert r["休"] == ("化", "木") and display_component("化") == "亻"

def test_levels_ignore_wanikani(fixtures):
    lv = parse_kanji_levels(fixtures / "kanji_mini.json")
    assert lv["休"] == 5 and all(v in (5, 4, 3, 2) for v in lv.values())

def test_vocab_cleaning(fixtures):
    v = {x.id: x for x in parse_vocab({5: fixtures / "n5_mini.csv", 4: fixtures / "n4_mini.csv"})}
    assert "足|あし" in v and v["足|あし"].variants == "脚"
    assert "結婚|けっこん" in v
    assert v["行く|いく"].variants == "ゆく"
    assert "～円|～えん" in v
    assert not any(x.written in ("いい", "じゃ") for x in v.values())
    assert v["会う|あう"].level == 5          # muncul di n5_mini dan n4_mini
    assert not any(c in i for i in v for c in ("; ", "(", " "))
```

- [ ] **Step 2: Jalankan, pastikan gagal.** Run: `.venv/Scripts/python -X utf8 -m pytest tests/test_parsers.py -q`. Expected: FAIL.
- [ ] **Step 3: Implementasi kelima modul** dengan signature di atas. `fetch_all` memakai `urllib.request.urlretrieve` dengan timeout 120 detik dan mencetak ukuran tiap file.
- [ ] **Step 4: Jalankan test, pastikan lolos.**
- [ ] **Step 5: Unduh data asli.** Run: `.venv/Scripts/python -X utf8 -c "from pathlib import Path; from kanjiapp_pipeline.sources import fetch_all; fetch_all(Path('../data/raw'))"`. Expected: 8 file di `data/raw/`; `kanjidic2.xml.gz` sekitar 1,5 MB.
- [ ] **Step 6: Commit** `feat(pipeline): source download and parsers`.

---

### Task 3: Bacaan utama (penjajaran furigana)

**Files:**
- Create: `pipeline/kanjiapp_pipeline/readings.py`
- Test: `pipeline/tests/test_readings.py`

**Interfaces:**
- Consumes: `KanjiInfo`, `Vocab`, `kata_to_hira`
- Produces:
  - `reading_variants(reading: str, kind: str) -> set[str]`
  - `align(written: str, reading: str, cands: dict[str, dict[str, list[tuple[str, str]]]]) -> list[tuple[int, str]] | None`, dengan `cands[kanji][variant] = [(kind, original_reading), …]`. Mengembalikan `(index_kanji_di_written, segmen)` untuk setiap kanji.
  - `primary_readings(kanji: dict[str, KanjiInfo], vocab: list[Vocab]) -> dict[str, set[tuple[str, str]]]`, berisi `(kind, original_reading)` per kanji.

Aturan varian (semua dalam hiragana):
- on: `kata_to_hira(r)` tanpa `-`; ditambah bentuk sokuon kalau berakhir つ/く/ち/き (`がく` → `がっ`); ditambah bentuk rendaku untuk kana pertama (か→が, さ→ざ, た→だ, は→ば dan ぱ, dst.).
- kun: bagian sebelum `.`, tanpa `-`; ditambah bentuk rendaku dan sokuon.

Penjajaran memakai DFS kiri ke kanan:
- Karakter kana di `written` harus cocok dengan kana yang sama di `reading`. Katakana disamakan ke hiragana, `～` dilewati di kedua sisi.
- Untuk karakter kanji, coba variannya dari yang terpanjang. Kalau ada seri, urutkan leksikografis.
- `々` memakai kandidat kanji sebelumnya.
- Hasil pertama yang menghabiskan kedua string dipakai. Kalau tidak ada, kembalikan `None`.

Kredit bacaan:
- Kun berokurigana (`やす.む`) hanya dikredit kalau okurigana dalam hiragana adalah awalan dari `written` setelah kanji itu.
- Kanji tanpa kredit sama sekali memakai on pertama dan kun pertama dari KANJIDIC2 (kalau ada).

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_kun_with_okurigana():   # 休む: やす.む dikredit, やす.まる tidak
    p = primary_readings(K, [V("休む|やすむ")])
    assert ("kun", "やす.む") in p["休"] and ("kun", "やす.まる") not in p["休"]

def test_sokuon_on():            # 学校 がっこう
    p = primary_readings(K, [V("学校|がっこう")])
    assert ("on", "ガク") in p["学"] and ("on", "コウ") in p["校"]

def test_repeat_mark_rendaku():  # 時々 ときどき
    assert ("kun", "とき") in primary_readings(K, [V("時々|ときどき")])["時"]

def test_jukujikun_no_alignment():  # 大人 おとな: tidak crash, tidak ada kredit dari kata ini
    assert align("大人", "おとな", cands(K)) is None

def test_fallback_first_on_kun():   # 本 tanpa kosakata
    assert primary_readings(K, [])["本"] == {("on", "ホン"), ("kun", "もと")}
```

`K` adalah dict `KanjiInfo` buatan tangan di file test (休 on キュウ, kun やす.む/やす.まる/やす.める; 学 on ガク; 校 on コウ; 時 on ジ, kun とき; 大 on ダイ/タイ, kun おお-; 人 on ジン/ニン, kun ひと; 本 on ホン, kun もと). `V(id)` membuat `Vocab` level 5.

- [ ] **Step 2: Jalankan, pastikan gagal.** **Step 3: Implementasi.** **Step 4: Jalankan, pastikan lolos.**
- [ ] **Step 5: Commit** `feat(pipeline): primary readings via furigana alignment`.

---

### Task 4: Urutan belajar dan kanji mirip

**Files:**
- Create: `pipeline/kanjiapp_pipeline/ordering.py`
- Test: `pipeline/tests/test_ordering.py`

**Interfaces:**
- Consumes: `KanjiInfo`, `display_component`
- Produces:
  - `learn_order(levels: dict[str, int], components: dict[str, tuple[str, ...]], info: dict[str, KanjiInfo]) -> list[str]`
  - `similar_kanji(levels, components, info, order: list[str]) -> dict[str, list[str]]`
  - `vocab_order(vocab: list[Vocab], levels: dict[str, int], order: list[str]) -> list[str]`, berisi ID kata `in_path` saja.

Aturan:
- `learn_order`:
  - Proses level 5, 4, 3, 2 berurutan.
  - Di dalam satu level, pakai topological sort Kahn dengan edge A → B kalau `display_component(c) == A` untuk salah satu komponen B, A ≠ B, dan A di level yang sama.
  - Antrean siap diurutkan dengan kunci `(freq is None, freq or 0, strokes, literal)`.
  - Siklus memunculkan `ValueError` yang menyebut kanji-kanjinya.
- `similar_kanji`:
  - Komponen dibandingkan dalam bentuk tampil.
  - Syaratnya Jaccard ≥ 0,5 dan selisih coretan ≤ 2.
  - Urutkan berdasarkan jumlah komponen bersama (menurun), selisih coretan (menaik), lalu posisi di `order`.
  - Ambil maksimal 3. Kandidatnya hanya kanji N5–N2.
- `vocab_order`:
  - `in_path` = semua kanji di `written` (kecuali `々`) ada di `levels`.
  - Urutkan berdasarkan `(-level, max posisi kanji-nya di order, id)`.

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_component_first_even_if_rarer():   # fixture: 木 freq 900, 休 freq 10, keduanya N5
    o = learn_order(LV, KR, INFO)
    assert o.index("木") < o.index("休")

def test_levels_never_go_back():             # kanji N4 freq 1 tetap setelah semua N5
    o = learn_order(LV, KR, INFO)
    assert [LV[k] for k in o] == sorted((LV[k] for k in o), reverse=True)

def test_similar():
    assert "体" in similar_kanji(LV, KR, INFO, learn_order(LV, KR, INFO))["休"]

def test_vocab_out_of_list_excluded():       # kata yang memuat kanji di luar N5–N2
    assert "鬱|うつ" not in vocab_order([V("鬱|うつ"), V("休む|やすむ")], LV, learn_order(LV, KR, INFO))
```

- [ ] **Step 2–4:** gagal → implementasi → lolos.
- [ ] **Step 5: Commit** `feat(pipeline): learning order and similar kanji`.

---

### Task 5: Terjemahan: ekspor todo dan muat hasil

**Files:**
- Create: `pipeline/kanjiapp_pipeline/translations.py`, `data/translations/glossary.md` (kerangka: tabel istilah EN → ID dan aturan gaya dari spec 6.5)
- Test: `pipeline/tests/test_translations.py`

**Interfaces:**
- Produces:
  - `BATCH_SIZE = 200`
  - `@dataclass(frozen=True) Translation(meaning_id: str, perlu_cek: bool)`
  - `class TranslationError(Exception)`. Pesannya memuat nama file dan ID.
  - `export_todo(kind: str, entries: list[dict], todo_dir: Path, done: dict[str, Translation]) -> list[Path]`. `entries` sudah terurut, dan setiap entri punya `id, text, level, readings, meaning_en`. Batch ke-n selalu `entries[(n-1)*200 : n*200]` dari daftar penuh, supaya penomoran stabil. File `<kind>_<nnn>.json` hanya ditulis kalau batch itu masih punya entri yang belum ada di `done`, dan isinya hanya entri yang belum selesai.
  - `load_translations(id_dir: Path, known_ids: set[str]) -> dict[str, Translation]`. Membaca semua `*.json` (array `{id, meaning_id, perlu_cek}`). Memunculkan `TranslationError` untuk JSON tidak valid, key hilang, ID ganda, ID tidak ada di `known_ids`, `meaning_id` kosong, atau `meaning_id` mengandung U+2014.

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_batch_numbering_stable(tmp_path):
    entries = [E(f"kanji:{i}") for i in range(450)]
    done = {f"kanji:{i}": T for i in range(200)}            # batch 1 selesai
    files = export_todo("kanji", entries, tmp_path, done)
    assert [f.name for f in files] == ["kanji_002.json", "kanji_003.json"]

@pytest.mark.parametrize("payload,needle", [
    ('[{"id":"kanji:休","meaning_id":"a"},{"id":"kanji:休","meaning_id":"b"}]', "kanji:休"),
    ('[{"id":"kanji:X","meaning_id":"a","perlu_cek":false}]', "kanji:X"),
    ('[{"id":"kanji:休","meaning_id":"","perlu_cek":false}]', "kanji:休"),
    ('[{"id":"kanji:休","meaning_id":"rehat — libur","perlu_cek":false}]', "kanji:休"),
    ('not json', "bad.json"),
])
def test_load_rejects(tmp_path, payload, needle):
    (tmp_path / "bad.json").write_text(payload, encoding="utf-8")
    with pytest.raises(TranslationError, match=needle):
        load_translations(tmp_path, {"kanji:休"})
```

- [ ] **Step 2–4:** gagal → implementasi → lolos.
- [ ] **Step 5: Commit** `feat(pipeline): translation todo export and loader`.

---

### Task 6: Bangun `content.db`, pemeriksaan, laporan, CLI

**Files:**
- Create: `pipeline/kanjiapp_pipeline/build_db.py`, `checks.py`, `report.py`, `__main__.py`
- Test: `pipeline/tests/test_build.py` (memakai fixture Task 2 dan terjemahan sementara di `tmp_path`)

**Interfaces:**
- Consumes: semua modul sebelumnya.
- Produces:
  - `build_content_db(out_path: Path, raw_dir: Path, translations_dir: Path, content_version: int) -> BuildResult`, dengan `BuildResult(violations: list[str], report_md: str)`
  - `run_checks(conn: sqlite3.Connection, levels: dict[str, int]) -> list[str]`
  - CLI `python -X utf8 -m kanjiapp_pipeline {fetch|todo|build}`:
    - `todo` menulis `data/translations/todo/`.
    - `build` menulis `build/content.db` dan `build/report.md`. Kalau ada pelanggaran, keluar dengan kode 1 dan mencetaknya.
    - `content_version` = `int(datetime.now(UTC).strftime("%Y%m%d%H%M%S"))`.

Skema (persis seperti ini; aplikasi Flutter di rencana 2 akan membacanya):

```sql
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);  -- content_version, built_at, sources
CREATE TABLE kanji(literal TEXT PRIMARY KEY, level INTEGER NOT NULL, learn_order INTEGER NOT NULL UNIQUE,
  strokes INTEGER NOT NULL, freq INTEGER, grade INTEGER, meaning_en TEXT NOT NULL,
  meaning_id TEXT, perlu_cek INTEGER NOT NULL DEFAULT 0);
CREATE TABLE kanji_reading(literal TEXT NOT NULL REFERENCES kanji, kind TEXT NOT NULL CHECK(kind IN('on','kun')),
  kana TEXT NOT NULL, romaji TEXT NOT NULL, is_primary INTEGER NOT NULL, pos INTEGER NOT NULL,
  PRIMARY KEY(literal, kind, kana));
CREATE TABLE component(char TEXT PRIMARY KEY, meaning_en TEXT NOT NULL, meaning_id TEXT, perlu_cek INTEGER NOT NULL DEFAULT 0);
CREATE TABLE kanji_component(literal TEXT NOT NULL REFERENCES kanji, pos INTEGER NOT NULL,
  component TEXT NOT NULL REFERENCES component, PRIMARY KEY(literal, pos));
CREATE TABLE kanji_similar(literal TEXT NOT NULL REFERENCES kanji, rank INTEGER NOT NULL,
  similar TEXT NOT NULL REFERENCES kanji, PRIMARY KEY(literal, rank));
CREATE TABLE vocab(id TEXT PRIMARY KEY, written TEXT NOT NULL, reading TEXT NOT NULL, romaji TEXT NOT NULL,
  level INTEGER NOT NULL, meaning_en TEXT NOT NULL, meaning_id TEXT, perlu_cek INTEGER NOT NULL DEFAULT 0,
  variants TEXT NOT NULL DEFAULT '', in_path INTEGER NOT NULL, learn_order INTEGER UNIQUE);
CREATE TABLE vocab_kanji(vocab_id TEXT NOT NULL REFERENCES vocab, pos INTEGER NOT NULL, literal TEXT NOT NULL,
  PRIMARY KEY(vocab_id, pos));
CREATE VIRTUAL TABLE kanji_fts USING fts5(literal UNINDEXED, meaning_id, meaning_en, kana, romaji,
  tokenize="unicode61 remove_diacritics 2");
CREATE VIRTUAL TABLE vocab_fts USING fts5(id UNINDEXED, written, reading, romaji, meaning_id, meaning_en,
  tokenize="unicode61 remove_diacritics 2");
```

Isi kolom:
- `kanji.meaning_en` = `meanings_en` digabung `"; "`.
- Isi `component.meaning_en`: pertama `RADICAL_NAMES_EN`, lalu arti pertama KANJIDIC2 untuk karakter itu setelah teks `radical (no. N)` dibuang, dan kalau tidak ada, `""`.
- `component.char` dan `kanji_component.component` memakai bentuk tampil.
- `kanji_fts.kana` berisi, untuk setiap bacaan, bentuk hiragana penuh tanpa `.`/`-` dan bentuk batangnya (sebelum `.`), dipisah spasi.
- `kanji_fts.romaji` berisi hal yang sama dalam romaji.
- Kosakata tahap 1 tidak diterjemahkan (`meaning_id` NULL).

Pemeriksaan (`run_checks`, sesuai spec 6.7):
- semua kunci `levels` ada di tabel `kanji`;
- setiap kanji punya `meaning_en` tidak kosong dan minimal satu `kanji_reading`;
- minimal satu bacaan `is_primary` per kanji;
- `level` tidak naik sepanjang `learn_order`;
- jumlah baris `kanji_fts` = jumlah baris `kanji`;
- setiap `vocab_kanji.literal` dari kata `in_path=1` ada di `kanji`.

Laporan (`report.md`):
- jumlah kanji per level;
- jumlah kata per level (total dan `in_path`);
- jumlah kanji/komponen tanpa `meaning_id`;
- jumlah `perlu_cek`;
- kanji di daftar level yang tidak ada di KANJIDIC2;
- jumlah kosakata yang gagal dijajarkan.

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_build_fixture(tmp_path, raw_fixture, tr_fixture):
    r = build_content_db(tmp_path / "c.db", raw_fixture, tr_fixture, content_version=1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    assert c.execute("select literal from kanji_fts where kanji_fts match 'yasu*'").fetchall() == [("休",)]
    assert c.execute("select literal from kanji_fts where kanji_fts match 'kyu*'").fetchall() == [("休",)]
    assert c.execute("select component from kanji_component where literal='休' order by pos").fetchall() == [("亻",), ("木",)]

def test_build_is_deterministic(tmp_path, raw_fixture, tr_fixture):
    q = "select literal, learn_order from kanji order by learn_order"
    a = build_content_db(tmp_path / "a.db", raw_fixture, tr_fixture, 1)
    b = build_content_db(tmp_path / "b.db", raw_fixture, tr_fixture, 2)
    ca, cb = sqlite3.connect(tmp_path / "a.db"), sqlite3.connect(tmp_path / "b.db")
    assert ca.execute(q).fetchall() == cb.execute(q).fetchall()
    assert ca.execute("select id, learn_order from vocab order by id").fetchall() == \
           cb.execute("select id, learn_order from vocab order by id").fetchall()

def test_missing_kanjidic_entry_is_violation(tmp_path, raw_fixture_with_unknown_kanji, tr_fixture):
    r = build_content_db(tmp_path / "c.db", raw_fixture_with_unknown_kanji, tr_fixture, 1)
    assert any("tidak ada di KANJIDIC2" in v for v in r.violations)
```

- [ ] **Step 2–4:** gagal → implementasi → lolos.
- [ ] **Step 5: Commit** `feat(pipeline): content.db builder, checks, report, CLI`.

---

### Task 7: Subset font

**Files:**
- Create: `pipeline/kanjiapp_pipeline/fonts.py`. Modify: `sources.py` (tambah unduhan font), `__main__.py` (subcommand `fonts`)
- Test: `pipeline/tests/test_fonts.py` (di-skip kalau `data/raw/fonts/` belum ada)

**Interfaces:**
- Produces: `charset(db_path: Path) -> str` dan `build_fonts(raw_fonts: Path, out_dir: Path, chars: str) -> list[Path]`

Sumber: `https://raw.githubusercontent.com/google/fonts/main/ofl/{notoserifjp/NotoSerifJP[wght].ttf, kleeone/KleeOne-SemiBold.ttf, literata/Literata[opsz,wght].ttf}` beserta `OFL.txt` masing-masing.

`charset` berisi:
- semua `kanji.literal`, `component.char`, serta karakter di `kanji_reading.kana`, `vocab.written`, dan `vocab.reading`;
- U+3040–U+30FF;
- `々ー・、。「」（）～`;
- ASCII 0x20–0x7E.

Keluaran di `build/fonts/`:
- `NotoSerifJP-Regular.ttf` (instance wght=400) dan `NotoSerifJP-SemiBold.ttf` (wght=600), keduanya di-subset ke `charset`;
- `KleeOne-SemiBold.ttf`, di-subset ke kanji, kana, dan komponen;
- `Literata-Regular.ttf` dan `Literata-SemiBold.ttf` (instance wght, opsz=14), tanpa subset;
- `OFL-NotoSerifJP.txt`, `OFL-KleeOne.txt`, `OFL-Literata.txt`.

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_subset_has_needed_glyphs_only(tmp_path):
    paths = build_fonts(RAW_FONTS, tmp_path, "休亻あア")
    cmap = TTFont(tmp_path / "NotoSerifJP-SemiBold.ttf").getBestCmap()
    assert ord("休") in cmap and ord("亻") in cmap and ord("鬱") not in cmap
    assert (tmp_path / "NotoSerifJP-SemiBold.ttf").stat().st_size < 200_000
```

- [ ] **Step 2–4:** gagal → implementasi (`fontTools.varLib.instancer.instantiateVariableFont`, `fontTools.subset.Subsetter`) → lolos.
- [ ] **Step 5: Commit** `feat(pipeline): font download and subsetting`.

---

### Task 8: Jalankan pipeline pada data asli

- [ ] **Step 1:** Run: `.venv/Scripts/python -X utf8 -m kanjiapp_pipeline build` (dari `pipeline/`).
  Expected:
  - keluar dengan kode 0;
  - `build/report.md` menunjukkan kanji N5 79, N4 166, N3 367, N2 367 (total 979);
  - kosakata ber-kanji sekitar 4.600 sebelum dedup.
  - Kalau ada pelanggaran, perbaiki penyebabnya, jangan pemeriksaannya.
- [ ] **Step 2:** Periksa contoh di DB:
  - `休`: komponen `亻 木`, bacaan utama memuat `キュウ` dan `やす.む`, kanji mirip memuat `体`;
  - posisi `木` < `休` di `learn_order`.
  - Catat 10 kanji N5 pertama di laporan.
- [ ] **Step 3:** Run `… -m kanjiapp_pipeline fonts` lalu `… -m kanjiapp_pipeline todo`.
  Expected: `build/fonts/` berisi 5 TTF + 3 OFL; `data/translations/todo/` berisi `kanji_001.json`…`kanji_005.json` dan `component_*.json`.
- [ ] **Step 4: Commit** `chore(pipeline): first full build` (kode saja; `build/` dan `todo/` di-ignore).

---

### Task 9: Terjemahkan arti kanji dan komponen

Dikerjakan agent di sesi Claude Code, mengikuti spec 6.5.

- [ ] **Step 1:** Lengkapi `data/translations/glossary.md` dengan istilah berulang sebelum mulai (mis. "radical" → tidak dipakai, "counter for …" → "satuan hitung …", "honorific …" → "awalan hormat").
- [ ] **Step 2:** Untuk tiap file todo, mulai dari `kanji_001` (N5) lalu urut:
  - tulis `data/translations/id/<nama yang sama>.json` berisi `{id, meaning_id, perlu_cek}`;
  - aturannya: 1–3 makna pendek dipisah koma, huruf kecil kecuali nama diri, tanpa em dash;
  - `perlu_cek: true` kalau arti Inggrisnya ambigu atau kanji itu jarang berdiri sendiri.
- [ ] **Step 3:** Setelah tiap file, jalankan `… -m kanjiapp_pipeline build`.
  Expected: kode 0, dan angka "tanpa meaning_id" di laporan turun sebanyak isi file. Commit tiap file: `content(translations): kanji_00N`.
- [ ] **Step 4:** Setelah semua selesai, `report.md` menunjukkan 0 kanji dan 0 komponen tanpa `meaning_id`. Cantumkan jumlah `perlu_cek` di ringkasan untuk Rizky.
