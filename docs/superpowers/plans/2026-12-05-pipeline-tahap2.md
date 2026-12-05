# Pipeline Data Tahap 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (Rizky memilih satu agent yang berganti peran, tanpa subagent). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `content.db` siap untuk kosakata: todo terjemahan kosakata, contoh kosakata per kanji, 3 pengecoh baca + 3 pengecoh tulis untuk setiap kata di jalur belajar, pemeriksaan tahap 2, dan arti Indonesia untuk 3.349 kata di jalur belajar.

**Architecture:** Menambah, tidak membongkar. Tabel `vocab`, `vocab_kanji`, `vocab_fts`, dan urutan kata sudah ada sejak tahap 1. Dua modul baru (`examples.py`, `distractors.py`) berisi fungsi murni yang dihitung di `load_pipeline_data`, lalu ditulis ke dua tabel baru (`kanji_example`, `vocab_distractor`). Pengecoh dihitung di pipeline (bukan di aplikasi) supaya bisa dites di Python, deterministik, dan diperiksa oleh `run_checks`.

**Tech Stack:** Python 3.11 (stdlib), `pytest`, `fonttools`. Tidak ada dependensi baru.

**Spec:** `docs/superpowers/specs/2026-12-05-kanji-app-design.md` (bagian 6.2, 6.4, 6.5, 6.7, 7.1, 8.2).

## Global Constraints

- Semua aturan Global Constraints dari `docs/superpowers/plans/2026-12-05-pipeline-tahap1.md` tetap berlaku (venv `pipeline/.venv`, `-X utf8`, sumber, level int 5..2, ID ber-namespace, tanpa em dash, `build/` dan `todo/` di-ignore).
- **Lebih mudah = angka lebih besar.** "Level kata ≤ level kanji" di spec 6.2/6.7 berarti `vocab.level >= kanji.level`.
- Skema `content.db` hanya **ditambah** (tabel baru). Tabel dan kolom tahap 1 tidak diubah, supaya aplikasi tahap 1 tetap jalan dengan `content.db` baru.
- Pengecoh hanya dibuat untuk kata `in_path = 1`. Setiap kata seperti itu punya tepat 3 pengecoh `baca` dan 3 pengecoh `tulis`.
- Pengecoh tidak boleh sama dengan jawaban yang sah:
  - baca: bacaan kata itu, bacaan di `variants`, dan bacaan semua kata lain yang tulisannya sama (homograf, mis. 一日 いちにち/ついたち);
  - tulis: tulisan kata itu, tulisan di `variants`, dan tulisan semua kata lain yang bacaannya sama (homofon, mis. 帰る/変える).
  Perbandingan bacaan memakai hiragana tanpa `～`.
- Kanji di pengecoh tulis hanya dari daftar kanji N5–N2 (font Klee One hanya berisi kanji di tabel `kanji`).
- Kata yang diawali/diakhiri `～` (`～円`) mempertahankan `～` di posisi yang sama pada semua pengecohnya.
- Untuk kata yang diawali `～`, bentuk bacaan dengan kana pertama di-dakuten/handakuten juga dianggap sah (～本 sah dibaca ～ぼん dan ～ぽん, seperti さんぼん dan いっぽん), jadi tidak boleh menjadi pengecoh.
- Contoh kosakata per kanji: maksimal 3, hanya kata `in_path = 1` dengan `vocab.level >= kanji.level`.
- Terjemahan kosakata mengikuti spec 6.5: kata utuh, 1–3 makna pendek dipisah koma, huruf kecil kecuali nama diri, `perlu_cek: true` kalau ragu.

## Review Focus

1. **Pengecoh yang ternyata jawaban sah** (homograf 人 ひと/にん, homofon 本/元 もと, varian 足/脚, kata hitung ～本 ～ぼん/～ぽん): pengguna yang menjawab benar akan dinilai salah. Dites di Task 4 dan diperiksa ulang oleh `run_checks` di Task 5.
2. **Kata ber-`～`** (`～本 ～ほん`): pengecoh harus tetap memakai `～` dan berupa kana yang wajar, bukan `～` yang hilang atau pindah. Dites di Task 4.
3. **Kata yang bacaannya tidak bisa dijajarkan** (jukujikun 大人 おとな, 今日 きょう; ada 1.270 kata seperti ini di data asli): tetap dapat 3 pengecoh dari sumber cadangan, tidak crash dan tidak kosong. Dites di Task 4.
4. **Build ulang tidak stabil**: dua build dari input yang sama harus menghasilkan contoh dan pengecoh yang identik, supaya kartu tidak berganti opsi setiap rilis konten. Dites di Task 5.
5. **Aplikasi tahap 1 rusak oleh `content.db` baru**: tabel tahap 1 tidak berubah, dan suite Flutter tetap hijau dengan aset baru. Diverifikasi di Task 6.

## Keputusan desain (diambil di plan ini)

- **Pengecoh dihitung di pipeline.** Spec 8.2 menyerahkan strateginya ke builder. Di pipeline, pengecoh bisa diuji, tetap sama antar-rilis, dan diperiksa sebelum dikirim. Biayanya: perubahan strategi pengecoh butuh build konten baru.
- **Homofon tidak pernah jadi pengecoh tulis.** Tanpa kalimat konteks, かえる bisa benar ditulis 帰る atau 変える. Aplikasi tahap 2 tetap perlu menampilkan arti di kartu tulis. Ini dicatat untuk plan aplikasi tahap 2.
- **Terjemahan di plan ini hanya untuk kata di jalur belajar** (file `vocab_001`–`vocab_017`, 3.349 kata; file `vocab_017` diterjemahkan utuh). Sisa 1.165 kata yang memuat kanji di luar N5–N2 hanya muncul di kamus dan tetap tampil dengan arti Inggris (spec 6.5 langkah 5) sampai Rizky memutuskan untuk menerjemahkannya.

---

### Task 1: Todo terjemahan kosakata

**Files:**
- Modify: `pipeline/kanjiapp_pipeline/build_db.py` (`todo_entries`)
- Modify: `pipeline/tests/make_fixtures.py` (`write_all` menerima baris CSV tambahan)
- Test: `pipeline/tests/test_build.py`

**Interfaces:**
- Produces: `todo_entries(d) -> dict[str, list[dict]]` sekarang punya kunci `"vocab"`. Entri: `{"id": "vocab:<id>", "text": written, "level": int, "readings": reading (ditambah " / <variants>" kalau ada), "meaning_en": str}`. Urutan: kata di jalur belajar menurut `d.vocab_order`, lalu sisanya urut `(-level, id)`.
- Produces: `write_all(d, kanji=KANJI, levels=LEVELS, extra: dict[int, str] | None = None) -> Path`. `extra[level]` adalah baris CSV (tanpa header) yang ditambahkan ke `n<level>.csv`.

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_todo_vocab_in_path_first(fixtures):
    d = load_pipeline_data(fixtures)
    ids = [e["id"] for e in todo_entries(d)["vocab"]]
    assert ids[:len(d.vocab_order)] == [f"vocab:{v}" for v in d.vocab_order]
    assert ids.index("vocab:結婚|けっこん") >= len(d.vocab_order)
    assert len(ids) == len(d.vocab) == len(set(ids))
    e = next(e for e in todo_entries(d)["vocab"] if e["id"] == "vocab:行く|いく")
    assert (e["text"], e["readings"], e["meaning_en"]) == ("行く", "いく / ゆく", "to go")


def test_write_all_extra_rows(tmp_path):
    raw = write_all(tmp_path / "raw", extra={4: "大体,だいたい,mostly,JLPT JLPT_N4,x1\n"})
    d = load_pipeline_data(raw)
    assert any(v.id == "大体|だいたい" and v.level == 4 for v in d.vocab)
```

- [ ] **Step 2:** `pipeline/.venv/Scripts/python -X utf8 -m pytest tests/test_build.py -q` → Expected: 2 gagal (`KeyError: 'vocab'`, `TypeError` argumen `extra`).
- [ ] **Step 3:** Implementasikan kedua perubahan.
- [ ] **Step 4:** Jalankan seluruh suite (`-m pytest -q`) → Expected: semua lulus.
- [ ] **Step 5: Commit** `feat(pipeline): vocab translation todo`

### Task 2: Contoh kosakata per kanji

**Files:**
- Create: `pipeline/kanjiapp_pipeline/examples.py`
- Test: `pipeline/tests/test_examples.py`

**Interfaces:**
- Consumes: `PipelineData` (`levels`, `order`, `kanji`, `vocab`, `vocab_order`), `readings.build_candidates`, `readings.align`.
- Produces:
  - `@dataclass(frozen=True) ExampleCand(vocab_id: str, unknown_kanji: bool, length: int, order: int, reading: str | None)`;
  - `rank_examples(cands: list[ExampleCand], n: int = 3) -> list[str]`;
  - `kanji_examples(d: PipelineData, n: int = 3) -> dict[str, list[str]]` (kunci: semua kanji, nilai bisa kosong).

Algoritma `rank_examples`: urutkan menurut `(unknown_kanji, length, order, vocab_id)`. Putaran 1 mengambil kandidat yang `reading`-nya belum terwakili (`None` dihitung sebagai satu kelompok bacaan). Putaran 2 mengisi sisa slot sesuai urutan. Berhenti di `n`.

Isi `ExampleCand` di `kanji_examples`, untuk kanji `k`:
- kandidat: kata di `d.vocab_order` yang memuat `k`, dengan `v.level >= d.levels[k]`;
- `unknown_kanji`: ada kanji lain di kata itu yang urutannya sesudah `k`;
- `length = len(v.written)`;
- `order`: posisi di `vocab_order`;
- `reading`: segmen bacaan `k` dari `align` (kemunculan pertama), atau `None` kalau tidak terjajar.

- [ ] **Step 1: Tulis test yang gagal**

```python
from kanjiapp_pipeline.examples import ExampleCand, kanji_examples, rank_examples

def c(vid, reading, unknown=False, length=2, order=0):
    return ExampleCand(vid, unknown, length, order, reading)

def test_rank_covers_readings_first():
    assert rank_examples([c("a", "だい"), c("b", "だい", order=1), c("x", "おお", length=3)], n=2) == ["a", "x"]

def test_rank_known_kanji_first():
    assert rank_examples([c("a", "だい", unknown=True), c("b", "たい", length=3)], n=1) == ["b"]

def test_rank_fills_and_handles_short_lists():
    assert rank_examples([c("a", "だい"), c("b", "だい", order=1), c("d", "だい", order=2), c("e", "だい", order=3)]) == ["a", "b", "d"]
    assert rank_examples([c("a", None)]) == ["a"]

def test_examples_same_or_easier_level_only(tmp_path):
    raw = write_all(tmp_path / "raw", extra={
        5: "大きい,おおきい,big,JLPT JLPT_N5,x1\n大木,たいぼく,big tree,JLPT JLPT_N5,x2\n",
        4: "大体,だいたい,mostly,JLPT JLPT_N4,x3\n"})
    ex = kanji_examples(load_pipeline_data(raw))
    assert set(ex["大"]) == {"大きい|おおきい", "大木|たいぼく"}      # 大体 (N4) tidak untuk 大 (N5)
    assert set(ex["体"]) == {"体|からだ", "大体|だいたい"}
    assert ex["本"] == []
```

- [ ] **Step 2:** `-m pytest tests/test_examples.py -q` → Expected: gagal karena `ModuleNotFoundError`.
- [ ] **Step 3:** Implementasikan `examples.py`.
- [ ] **Step 4:** Suite penuh → Expected: lulus.
- [ ] **Step 5: Commit** `feat(pipeline): vocab examples per kanji`

### Task 3: Bahan pengecoh baca

**Files:**
- Create: `pipeline/kanjiapp_pipeline/distractors.py`
- Test: `pipeline/tests/test_distractors.py`

**Interfaces:**
- Consumes: `readings.align`, `readings.build_candidates`, `readings._base` (jadikan publik sebagai `reading_base`), `kana.to_romaji`.
- Produces:
  - `reading_mutations(h: str) -> list[str]`: mutasi bunyi satu langkah pada hiragana polos (tanpa `～`);
  - `reading_swaps(written: str, reading: str, cands: Candidates, kanji: dict[str, KanjiInfo]) -> list[str]`: segmen satu kanji diganti dengan bacaan lain kanji itu;
  - `pick(primary: list[list[str]], fallback: list[str], invalid: set[str], n: int = 3) -> list[str]`: ambil bergiliran dari daftar `primary`, lalu `fallback` kalau masih kurang; lewati yang ada di `invalid` atau sudah terambil.

Aturan `reading_mutations`, untuk setiap posisi `i` dari kiri, dengan urutan jenis seperti di bawah:
1. Dakuten: kana tak bersuara ↔ bersuara (か↔が, は↔ば/ぱ). ぢ dan づ tidak pernah dihasilkan.
2. Sokuon:
   - hapus `っ` di posisi `i`;
   - sisipkan `っ` sebelum kana baris k/s/t/p, kalau `i > 0` dan kana sebelumnya bukan `っ`/`ん`.
3. Vokal panjang:
   - hapus `う` setelah suku bervokal o/u, dan hapus `い` setelah suku bervokal e;
   - sisipkan `う` setelah suku bervokal o/u, atau `い` setelah suku bervokal e, kalau kana berikutnya belum sama.
   Vokal ditentukan dari huruf terakhir `to_romaji(h[:i+1])`, dan suku yang diikuti ゃゅょ tidak diproses di posisi itu.
4. Yōon: ゃゅょ ↔ やゆよ setelah kana baris i (き し ち に ひ み り ぎ じ び ぴ).

Hasil dibuang kalau:
- sama dengan `h`;
- diawali kana kecil, `っ`, atau `ん`;
- diakhiri `っ`;
- memuat `っ` yang tidak diikuti kana baris k/s/t/p.

Duplikat juga dibuang (yang pertama dipertahankan).

`reading_swaps`: posisi tiap segmen di bacaan dihitung dengan berjalan sepanjang `written`. Kana memakai 1 karakter, kanji memakai panjang segmennya. Untuk tiap kanji, dengan urutan on lalu kun sesuai KANJIDIC, setiap `reading_base` yang berbeda dari segmen menghasilkan satu kandidat. Kalau `align` mengembalikan `None`, hasilnya `[]`.

- [ ] **Step 1: Tulis test yang gagal**

```python
import pytest
from make_fixtures import KANJI
from kanjiapp_pipeline.distractors import pick, reading_mutations, reading_swaps
from kanjiapp_pipeline.kanjidic import KanjiInfo
from kanjiapp_pipeline.readings import build_candidates

INFO = {k: KanjiInfo(k, s, f, g, tuple(m), tuple(on), tuple(kun)) for k, (s, f, g, on, kun, m) in KANJI.items()}
CANDS = build_candidates(INFO)

def test_mutations_exact():
    assert reading_mutations("からだ") == ["がらだ", "からた"]

@pytest.mark.parametrize("h,expected", [
    ("がっこう", {"かっこう", "がこう", "がっこ"}),
    ("きょう", {"ぎょう", "きよう", "きょ"}),
    ("せんせい", {"ぜんせい", "せんぜい", "せんせ"}),
])
def test_mutations_include(h, expected):
    out = reading_mutations(h)
    assert expected <= set(out) and h not in out and len(out) == len(set(out))

def test_mutations_phonotactics():
    for h in ("がっこう", "きょう", "せんせい", "やすむ", "からだ", "しんぶん"):
        for m in reading_mutations(h):
            assert m[0] not in "っんゃゅょ" and not m.endswith("っ")
            assert all(m[i + 1] in "かきくけこさしすせそたちつてとぱぴぷぺぽ" for i, ch in enumerate(m) if ch == "っ")

def test_reading_swaps():
    assert reading_swaps("学校", "がっこう", CANDS, INFO) == ["がくこう", "まなこう", "がっきょう"]
    assert reading_swaps("大人", "おとな", CANDS, INFO) == []

def test_pick():
    assert pick([["a", "b"], ["c"], ["d", "e"]], [], {"b"}) == ["a", "c", "d"]
    assert pick([["x", "x"], []], ["y", "z", "w"], set()) == ["x", "y", "z"]
    assert pick([[]], ["y"], set()) == ["y"]
```

- [ ] **Step 2:** `-m pytest tests/test_distractors.py -q` → Expected: gagal karena `ModuleNotFoundError`.
- [ ] **Step 3:** Implementasikan. Ganti nama `_base` menjadi `reading_base` di `readings.py` dan perbarui pemakainya.
- [ ] **Step 4:** Suite penuh → Expected: lulus.
- [ ] **Step 5: Commit** `feat(pipeline): reading distractor sources`

### Task 4: Pengecoh tulis dan `build_distractors`

**Files:**
- Modify: `pipeline/kanjiapp_pipeline/distractors.py`
- Modify: `pipeline/kanjiapp_pipeline/build_db.py` (field baru di `PipelineData`, diisi di `load_pipeline_data`)
- Test: `pipeline/tests/test_distractors.py`

**Interfaces:**
- Produces:
  - `homophone_index(cands: Candidates, order: list[str]) -> dict[str, list[str]]`: varian bacaan → kanji N5–N2 yang memilikinya, urut `learn_order`;
  - `writing_swaps(written, reading, cands, similar: dict[str, list[str]], by_reading: dict[str, list[str]]) -> list[str]`: untuk setiap posisi kanji (selain `々`), ganti dengan kanji mirip; setelah semua posisi, ganti dengan kanji homofon segmen itu (bukan kanji itu sendiri);
  - `nearest_kanji_swaps(written: str, order: list[str]) -> list[str]`: kanji terakhir di kata diganti dengan kanji di urutan p+1, p−1, p+2, p−2, …;
  - `build_distractors(d: PipelineData) -> dict[str, dict[str, list[str]]]`: `{vocab_id: {"baca": [3], "tulis": [3]}}` untuk setiap kata di `d.vocab_order`;
  - `PipelineData.examples: dict[str, list[str]]` dan `PipelineData.distractors` (diisi di `load_pipeline_data`).

`build_distractors`, untuk kata `v` (bacaan polos `h` = hiragana tanpa `～`):
- **baca**: `pick([reading_swaps(...), reading_mutations(h)], fallback, invalid)`.
  - `fallback`: bacaan polos kata lain di jalur belajar, urut `(abs(len - len(h)), posisi di vocab_order)`.
  - Setiap hasil diberi kembali `～` di depan/belakang seperti bacaan aslinya.
- **tulis**: `pick([writing_swaps(...)], nearest_kanji_swaps(...), invalid)`.
- `invalid`: lihat Global Constraints, termasuk varian dakuten/handakuten kana pertama untuk kata yang diawali `～`.

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_writing_swaps_and_nearest():
    out = writing_swaps("学校", "がっこう", CANDS, {"学": ["字"], "校": ["柱"]}, {"がっ": ["学"], "こう": ["校", "高", "工"]})
    assert out == ["字校", "学柱", "学高", "学工"]
    assert nearest_kanji_swaps("大きい", ["木", "人", "大", "本"]) == ["本きい", "人きい", "木きい"]

EXTRA = {5: "人,ひと,person,JLPT JLPT_N5,x1\n人,にん,counter for people,JLPT JLPT_N5,x2\n"
            "本,もと,origin,JLPT JLPT_N5,x3\n元,もと,origin,JLPT JLPT_N5,x4\n"
            "～本,～ほん,counter for long objects,JLPT JLPT_N5,x5\n大人,おとな,adult,JLPT JLPT_N5,x6\n"}

@pytest.fixture
def dis(tmp_path):
    kanji = dict(KANJI, 元=(4, 192, 2, ["ゲン", "ガン"], ["もと"], ["origin"]))
    raw = write_all(tmp_path / "raw", kanji=kanji, levels=dict(LEVELS, 元=5), extra=EXTRA)
    return build_distractors(load_pipeline_data(raw))

def test_never_a_valid_answer(dis):
    assert "にん" not in dis["人|ひと"]["baca"] and "ひと" not in dis["人|にん"]["baca"]
    assert "元" not in dis["本|もと"]["tulis"] and "本" not in dis["元|もと"]["tulis"]

def test_three_distinct_each(dis):
    for vid, x in dis.items():
        for kind in ("baca", "tulis"):
            assert len(x[kind]) == 3 == len(set(x[kind])), (vid, kind, x[kind])

def test_tilde_kept(dis):
    assert not {"～ぼん", "～ぽん"} & set(dis["～本|～ほん"]["baca"])
    assert all(r.startswith("～") and r[1:] and all("ぁ" <= ch <= "ゟ" for ch in r[1:]) for r in dis["～本|～ほん"]["baca"])
    assert all(w.startswith("～") for w in dis["～本|～ほん"]["tulis"])

def test_unaligned_word_uses_fallback(dis):
    assert len(dis["大人|おとな"]["baca"]) == 3 and len(dis["大人|おとな"]["tulis"]) == 3
```

- [ ] **Step 2:** `-m pytest tests/test_distractors.py -q` → Expected: test baru gagal (`ImportError`).
- [ ] **Step 3:** Implementasikan. Isi `PipelineData.examples` (Task 2) dan `.distractors` di `load_pipeline_data`.
- [ ] **Step 4:** Suite penuh → Expected: lulus.
- [ ] **Step 5: Commit** `feat(pipeline): writing distractors and per-word distractor sets`

### Task 5: Tulis ke `content.db`, pemeriksaan, laporan, font

**Files:**
- Modify: `pipeline/kanjiapp_pipeline/build_db.py` (`SCHEMA_SQL`, `_write`)
- Modify: `pipeline/kanjiapp_pipeline/checks.py`, `pipeline/kanjiapp_pipeline/report.py`, `pipeline/kanjiapp_pipeline/fonts.py` (`charset`)
- Test: `pipeline/tests/test_build.py`, `pipeline/tests/test_fonts.py`

**Interfaces:**
- Produces (skema, hanya tambahan):

```sql
CREATE TABLE kanji_example(literal TEXT NOT NULL REFERENCES kanji, rank INTEGER NOT NULL,
  vocab_id TEXT NOT NULL REFERENCES vocab, PRIMARY KEY(literal, rank));
CREATE TABLE vocab_distractor(vocab_id TEXT NOT NULL REFERENCES vocab, kind TEXT NOT NULL CHECK(kind IN('baca','tulis')),
  rank INTEGER NOT NULL, text TEXT NOT NULL, PRIMARY KEY(vocab_id, kind, rank), UNIQUE(vocab_id, kind, text));
```

  `rank` dimulai dari 1.

- Produces: pelanggaran baru di `run_checks` (teks pesan harus memuat ID kata atau kanji):
  - contoh yang `vocab.level < kanji.level`;
  - contoh yang kanjinya tidak ada di kata (`vocab_kanji`);
  - kata `in_path` yang tidak punya tepat 3 pengecoh `baca` dan 3 pengecoh `tulis`;
  - pengecoh `baca` yang sama dengan bacaan polos kata mana pun yang tulisannya sama;
  - pengecoh `tulis` yang sama dengan tulisan kata mana pun yang bacaannya sama;
  - kata `in_path` dengan `meaning_en` kosong;
  - jumlah baris `vocab_fts` ≠ jumlah baris `vocab`.

  Keunikan ID kosakata (spec 6.7) sudah dijamin oleh `PRIMARY KEY` tabel `vocab`, jadi tidak perlu pemeriksaan terpisah.
- Produces: `report.md` mendapat baris:
  - `- Kosakata tanpa meaning_id: <jalur belajar> / <total>`;
  - `perlu_cek` kosakata;
  - kanji tanpa contoh kosakata.
- Produces: `charset(db)` juga membaca `SELECT text FROM vocab_distractor`.

- [ ] **Step 1: Tulis test yang gagal**

```python
def test_build_writes_examples_and_distractors(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    assert c.execute("select vocab_id from kanji_example where literal='休'").fetchall() == [("休む|やすむ",)]
    assert c.execute("select kind, count(*) from vocab_distractor where vocab_id='体|からだ' group by kind").fetchall() == [("baca", 3), ("tulis", 3)]
    assert "Kosakata tanpa meaning_id" in r.report_md

def test_checks_catch_bad_rows(tmp_path, fixtures, tr_fixture):
    build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    c = sqlite3.connect(tmp_path / "c.db")
    with c:
        c.execute("update vocab_distractor set text='からだ' where vocab_id='体|からだ' and kind='baca' and rank=1")
        c.execute("delete from vocab_distractor where vocab_id='休む|やすむ' and kind='tulis' and rank=3")
        c.execute("insert into kanji_example values('休', 9, '体|からだ')")
    v = run_checks(c, LEVELS)
    assert any("体|からだ" in x and "baca" in x for x in v)
    assert any("休む|やすむ" in x and "tulis" in x for x in v)
    assert any("休" in x and "体|からだ" in x for x in v)
```

  Tambahkan ke `test_build_is_deterministic`:
  - `"select literal, rank, vocab_id from kanji_example order by 1, 2"`;
  - `"select vocab_id, kind, rank, text from vocab_distractor order by 1, 2, 3"`.

  Tambahkan ke `test_fonts.py`: `test_charset_includes_distractor_text`. Test ini membangun DB fixture, lalu memastikan setiap karakter di `vocab_distractor.text` ada di `charset(db)`.

- [ ] **Step 2:** `-m pytest -q` → Expected: test baru gagal (`no such table: kanji_example`).
- [ ] **Step 3:** Implementasikan.
- [ ] **Step 4:** Suite penuh → Expected: lulus.
- [ ] **Step 5: Commit** `feat(pipeline): write examples and distractors with phase 2 checks`

### Task 6: Jalankan pada data asli

- [ ] **Step 1:** Jalankan `-m kanjiapp_pipeline build` lalu baca `build/report.md`.
  Expected:
  - kode 0, pelanggaran "Tidak ada";
  - kosakata jalur belajar 3.349;
  - kanji per level tetap 79/166/367/367.
- [ ] **Step 2:** Cek mutu dengan mata. Cetak 40 kata acak di jalur belajar (seed tetap 2026) beserta pengecoh baca dan tulisnya, plus contoh kosakata 15 kanji acak. Cari:
  - pengecoh yang sebenarnya jawaban sah;
  - kana yang mustahil diucapkan;
  - pengecoh yang terlalu jauh (beda panjang jauh, tidak mirip).
  Setiap pola masalah diperbaiki lewat test RED→GREEN di modul terkait dan dicatat sebagai `Ruling:` di ledger. Satu kasus aneh yang tidak berpola cukup dicatat.
- [ ] **Step 3:** Jalankan `-m kanjiapp_pipeline todo`.
  Expected: `vocab: 23 file todo` (4.514 kata), dan file `vocab_017` memuat kata jalur belajar terakhir.
- [ ] **Step 4:** Jalankan `-m kanjiapp_pipeline fonts` lalu `-m kanjiapp_pipeline app`, kemudian di `app/` jalankan `flutter test`.
  Expected: suite Flutter tetap hijau dengan `content.db` baru (Review Focus 5).
- [ ] **Step 5: Commit** perbaikan dari Step 2, kalau ada: `fix(pipeline): …`.

### Task 7: Terjemahkan kosakata jalur belajar (`vocab_001`–`vocab_017`)

Dikerjakan agent di sesi Claude Code, mengikuti spec 6.5.

- [ ] **Step 1:** Tambahkan aturan kosakata ke `data/translations/glossary.md`, lalu commit bersama file pertama:
  - kata kerja memakai bentuk dasar tanpa "untuk" ("to go" = "pergi");
  - pasangan transitif/intransitif dibedakan (開く あく = "terbuka", 開ける = "membuka");
  - kata sifat tanpa "yang";
  - kata benda する ditulis sebagai kata benda ("pernikahan, menikah");
  - "counter for …" = "satuan hitung …";
  - kata ber-`～` diterjemahkan sebagai akhiran ("～円" = "yen (satuan uang)").
- [ ] **Step 2:** Untuk tiap file `vocab_001` … `vocab_017` secara berurutan:
  - tulis `data/translations/id/vocab_NNN.json` berisi `{id, meaning_id, perlu_cek}` untuk semua entri di todo;
  - `perlu_cek: true` kalau arti Inggrisnya ambigu atau terlalu teknis.
- [ ] **Step 3:** Setelah tiap file, jalankan `-m kanjiapp_pipeline build`.
  Expected: kode 0, dan angka kosakata tanpa `meaning_id` turun sebanyak isi file.
  Commit tiap 2–3 file: `content(translations): vocab_00N–00M`.
- [ ] **Step 4:** Setelah `vocab_017` selesai:
  - `report.md` menunjukkan 0 kosakata jalur belajar tanpa `meaning_id`;
  - jalankan ulang `fonts` dan `app` karena teks arti tidak memengaruhi font, tetapi `content.db` di aset harus versi terbaru;
  - cantumkan jumlah `perlu_cek` kosakata di ringkasan untuk Rizky.
