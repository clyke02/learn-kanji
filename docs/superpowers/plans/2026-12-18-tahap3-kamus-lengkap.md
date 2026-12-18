# Tahap 3 bagian 1: Kamus Lengkap dan Kanji N1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Semua kanji KANJIDIC2 dan semua kata JMdict bisa dicari di kamus, kanji N1 masuk jalur belajar setelah N2, dan kanji apa pun bisa dimasukkan ke antrean belajar.

**Architecture:** Pipeline Python menulis semua kanji ke tabel `kanji` (`level = 0` dan `learn_order` NULL untuk yang di luar jalur) dan semua kata JMdict ke tabel `vocab` (`in_path = 0`, `level = 0`, kolom baru `common`). Aplikasi Flutter membatasi kueri jalur belajar ke `level > 0` / `learn_order IS NOT NULL`, menampilkan label "di luar jalur belajar", dan memberi pesan untuk karakter yang tidak ada di data.

**Tech Stack:** Python 3.11 + sqlite3 + fontTools (pipeline), Flutter 3.50 + drift 2.35.4 + GetX (aplikasi).

**Spec:** `docs/superpowers/specs/2026-12-18-tahap3-kamus-lengkap-design.md`

## Global Constraints

- Bahasa teks UI dan pesan: Indonesia. Tanpa em dash (`—`) di UI, terjemahan, dan pesan (`grep "—" lib` harus kosong).
- Arsitektur: clean architecture + GetX. Widget kecil, layar ±100 baris atau kurang, navigasi lewat `context.push`.
- Antislop DURING aktif untuk layar yang disentuh. Gate di akhir (Task 10).
- Git: satu commit per task (boleh lebih), **tanpa** trailer `Co-Authored-By`, tanpa push. Branch `tahap3-kamus`.
- Line ending dipertahankan per file (sebagian file CRLF). Cek dengan `git ls-files --eol <file>` sebelum menulis ulang file.
- Test pipeline: `cd pipeline && .venv/Scripts/python -m pytest -q`. Test aplikasi: `cd app && flutter test`. Analyzer: `flutter analyze` harus bersih.
- Arti kata dan kanji di luar jalur: Inggris saja. Kanji N1: Indonesia lewat alur terjemahan (Task 9).
- Tidak ada migrasi `user.db`.

## Review Focus

1. Input kamus campuran kanji yang ada dan yang tidak ada (`朝仝`): 朝 tetap tampil, dan 仝 mendapat pesan "仝 tidak ada di data kamus.". Test di Task 7.
2. Kata JMdict yang hanya ditulis dengan kana (`ありがとう`): detail kata tampil tanpa daftar kanji dan tanpa crash. Test di Task 8.
3. Kanji level 0 yang sudah dijadikan kartu (`kanji:凪`): muncul di ulangan jatuh tempo tapi tidak dihitung di progres level. Test di Task 6.
4. Kata JMdict dengan arti sangat panjang di baris hasil kamus dan detail, di layar 320 dp dengan teks 1,3×: tanpa overflow. Test di Task 8.
5. Pencarian satu kanji yang sangat umum (`人`, ribuan kata): tetap mengembalikan 50 hasil dengan kata jalur belajar di depan, dalam waktu wajar. Test di Task 6.

---

## Rulings sebelum mulai (dari pembacaan kode)

- **R1 (spec 4.4):** JMdict memuat 2 karakter yang tidak ada di KANJIDIC2 (仝, 靑). Pemeriksaan "setiap kanji di kata JMdict ada di tabel kanji" diganti dengan dua aturan. Pertama, `vocab_kanji` hanya berisi karakter yang ada di tabel `kanji`. Kedua, karakter yang dilewati dicantumkan di `report.md`. Kalau aturan lama dipakai, build gagal terus. Biayanya kalau salah: kata seperti 仝 tidak punya daftar kanji di detail.
- **R2 (spec 6):** Tidak ada emulator di PC ini. Kecepatan diukur dengan test di PC (Task 6). Rizky mengecek manual di HP saat mencoba APK. Pencarian kata berinput kanji memakai indeks `vocab_kanji(literal)`, tidak memakai `LIKE` penuh, sehingga tidak perlu indeks trigram. Biayanya kalau salah: HP lebih lambat dari PC, dan baru ketahuan saat dicoba.
- **R3:** Pengecoh pilihan ganda dihitung dari jalur yang sekarang menyertakan N1. Pengecoh kata N5–N2 boleh berubah. Pemeriksaan "3 pengecoh, tidak ada yang sah" tetap menjaga mutunya. Biayanya kalau salah: soal yang sudah dikenal Rizky tampil dengan opsi berbeda.
- **R4:** `openTestDb` dan `backup_test` memakai `assets/content.db` langsung (ATTACH baca-saja), tidak menyalinnya per test lagi. Dengan `content.db` sekitar 45 MB, menyalin per test menulis sekitar 7 GB per run dan tidak pernah dibersihkan.

---

### Task 1: Pipeline, semua kanji dan N1 di jalur

**Files:**
- Modify: `pipeline/kanjiapp_pipeline/levels.py`, `ordering.py`, `build_db.py`, `checks.py`, `report.py`
- Modify: `pipeline/tests/make_fixtures.py`
- Test: `pipeline/tests/test_build.py`

**Interfaces:**
- Produces:
  - `VALID_LEVELS = (5, 4, 3, 2, 1)`.
  - `learn_order()` memproses level 5→1.
  - `PipelineData` mendapat dua field baru: `all_kanji: dict[str, KanjiInfo]` (semua KANJIDIC2) dan `extra: list[str]`. `extra` berisi kanji yang tidak ada di `levels`, urut frekuensi lalu literal dengan kunci `_key`. `kanji` dan `levels` tetap berarti kanji jalur (sekarang 5–1).
  - Skema: `kanji.learn_order INTEGER UNIQUE` (boleh NULL). `vocab` mendapat `common INTEGER NOT NULL DEFAULT 0`. Indeks baru: `CREATE INDEX vocab_kanji_literal ON vocab_kanji(literal)` dan `CREATE INDEX vocab_path ON vocab(in_path, learn_order)`.

- [ ] **Step 1: Perluas fixture.** Tambahkan ke `KANJI`:
  - `"一": (1, 2, 1, ["イチ", "イツ"], ["ひと-", "ひと.つ"], ["one"])`;
  - `"朝": (12, 492, 2, ["チョウ"], ["あさ"], ["morning"])`;
  - `"凪": (6, None, None, [], ["なぎ", "な.ぐ"], ["lull", "calm"])`;
  - `"鬱": (29, None, None, ["ウツ"], ["ふさ.ぐ"], ["gloom"])`.
  
  Tambahkan baris KRAD `"一 : 一"`, `"朝 : 十 日 月"`, `"凪 : 几 止"`, `"鬱 : 木 缶"`. `LEVELS` tidak berubah; `一` sudah ditulis sebagai N1 di `kanji.json` fixture. `_kanjidic_xml` harus menangani `freq`/`grade` None dengan tidak menulis tag-nya.

- [ ] **Step 2: Tulis test yang gagal** di `test_build.py`:

```python
def test_all_kanji_and_n1(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    assert c.execute("select level from kanji where literal='一'").fetchone() == (1,)
    last5 = c.execute("select max(learn_order) from kanji where level > 1").fetchone()[0]
    assert c.execute("select learn_order from kanji where literal='一'").fetchone()[0] > last5
    for k in ("凪", "朝", "鬱"):
        assert c.execute("select level, learn_order from kanji where literal=?", (k,)).fetchone() == (0, None)
    assert c.execute("select kana, is_primary from kanji_reading where literal='凪' order by pos").fetchall() == [("なぎ", 1), ("な.ぐ", 0)]
    assert c.execute("select literal from kanji_fts where kanji_fts match 'nagi*'").fetchall() == [("凪",)]
    assert c.execute("select count(*) from kanji_component where literal='凪'").fetchone() == (2,)
    assert c.execute("select count(*) from kanji_similar where literal='凪'").fetchone() == (0,)
```

- [ ] **Step 3: Jalankan.** Perintah: `.venv/Scripts/python -m pytest -q tests/test_build.py`. Diharapkan: `test_all_kanji_and_n1` GAGAL (一 tidak ada di tabel / level 0 tidak ada).

- [ ] **Step 4: Implementasi.**
  - `VALID_LEVELS` dan loop `learn_order` ditambah level 1.
  - `load_pipeline_data` mengisi `all_kanji`, `extra`, dan `components` untuk kanji jalur dan `extra`. `component_en` dihitung untuk semuanya. `similar_kanji` tetap hanya untuk jalur.
  - Bacaan utama `extra` memakai `primary_readings({k: all_kanji[k] for k in extra}, [], all_kanji)`, yang berujung ke fallback.
  - `_write` menulis kanji jalur seperti sekarang, lalu `extra` dengan `level=0`, `learn_order=NULL`, `meaning_id=NULL`, baris bacaan, komponen, dan FTS.
  - `checks.py`: pemeriksaan "meaning_en kosong", "tidak punya bacaan", dan "tidak punya bacaan utama" dibatasi `level > 0`. Pemeriksaan urutan level memakai `WHERE learn_order IS NOT NULL`.
  - `report.py`: kueri per level, "tanpa meaning_id", "tanpa contoh", dan "10 kanji pertama" dibatasi `level > 0` / `learn_order IS NOT NULL`. Tambahkan baris `- Kanji di luar jalur: {n}`.

- [ ] **Step 5: Jalankan semua test pipeline.** Diharapkan: semua LULUS. Test lama yang memakai fixture tetap hijau.

- [ ] **Step 6: Commit.** `git commit -m "feat(pipeline): semua kanji KANJIDIC2 di tabel kanji, N1 masuk jalur belajar"`

---

### Task 2: Pipeline, kata JMdict

**Files:**
- Create: `pipeline/kanjiapp_pipeline/jmdict.py`
- Modify: `pipeline/kanjiapp_pipeline/sources.py`, `build_db.py`, `checks.py`, `report.py`, `pipeline/tests/make_fixtures.py`
- Test: `pipeline/tests/test_jmdict.py`, `pipeline/tests/test_build.py`

**Interfaces:**
- Consumes: `PipelineData.levels` dan `all_kanji` dari Task 1.
- Produces:
  - `@dataclass(frozen=True) class JmWord: id: str; written: str; reading: str; variants: str; meaning_en: str; common: bool`.
  - `parse_jmdict(path: Path) -> list[JmWord]`.
  - `merge_jmdict(words: list[JmWord], taken_ids: set[str]) -> list[JmWord]`.
  - `PipelineData.jm: list[JmWord]`, sudah digabung dan tanpa ID JLPT.
  - `SOURCES["JMdict_e.gz"] = "http://ftp.edrdg.org/pub/Nihongo/JMdict_e.gz"`.

- [ ] **Step 1: Fixture JMdict.** `write_all` menulis `JMdict_e.gz`. Isinya diawali DOCTYPE dengan entity internal (`<!DOCTYPE JMdict [<!ENTITY n "noun (common) (futsuumeishi)">]>`). Setiap `<sense>` punya `<pos>&n;</pos>`. Entri (`ent_seq` urut):
  1. keb 朝凪 dan 朝なぎ, reb あさなぎ, gloss "morning calm (over the ocean)", tanpa pri;
  2. keb 休む, reb やすむ, gloss "to rest", `ke_pri` ichi1;
  3. reb ありがとう saja, `re_pri` ichi1, gloss "thank you";
  4. keb 本, reb もと, gloss "origin";
  5. keb 本, reb もと, gloss "base";
  6. keb 一つ, reb ひとつ, `ke_pri` ichi1, gloss "one";
  7. keb 仝, reb どう, gloss "ditto mark";
  8. keb 鬱々, reb うつうつ, dua sense: "gloomy" dan "melancholy".

- [ ] **Step 2: Tulis test yang gagal** `tests/test_jmdict.py`:

```python
def test_parse_jmdict(fixtures):
    w = {x.id: x for x in parse_jmdict(fixtures / "JMdict_e.gz")}
    assert w["朝凪|あさなぎ"] == JmWord("朝凪|あさなぎ", "朝凪", "あさなぎ", "朝なぎ", "morning calm (over the ocean)", False)
    assert w["ありがとう|ありがとう"].written == "ありがとう" and w["ありがとう|ありがとう"].common
    assert w["鬱々|うつうつ"].meaning_en == "gloomy / melancholy"

def test_merge_jmdict_drops_jlpt_ids_and_joins_duplicates(fixtures):
    merged = {x.id: x for x in merge_jmdict(parse_jmdict(fixtures / "JMdict_e.gz"), {"休む|やすむ"})}
    assert "休む|やすむ" not in merged
    assert merged["本|もと"].meaning_en == "origin / base"
    assert list(merged) == sorted(merged, key=list(merged).index)  # urutan file dipertahankan
```

  Tambahkan ke `test_build.py`:

```python
def test_build_jmdict_words(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    assert c.execute("select in_path, level, learn_order, common, romaji from vocab where id='朝凪|あさなぎ'").fetchone() == (0, 0, None, 0, "asanagi")
    assert c.execute("select level, in_path, meaning_en, common from vocab where id='休む|やすむ'").fetchone() == (5, 1, "to rest", 1)
    assert c.execute("select common from vocab where id='ありがとう|ありがとう'").fetchone() == (1,)
    assert c.execute("select count(*) from vocab_kanji where vocab_id='ありがとう|ありがとう'").fetchone() == (0,)
    assert c.execute("select literal from vocab_kanji where vocab_id='朝凪|あさなぎ' order by pos").fetchall() == [("朝",), ("凪",)]
    assert c.execute("select count(*) from vocab_kanji where vocab_id='仝|どう'").fetchone() == (0,)
    assert c.execute("select id from vocab_fts where vocab_fts match 'asanagi*'").fetchall() == [("朝凪|あさなぎ",)]
    assert c.execute("select kana from kanji_reading where literal='一' and is_primary=1").fetchall() == [("ひと.つ",)]
    assert "仝" in r.report_md
```

- [ ] **Step 3: Jalankan.** Diharapkan: GAGAL dengan `ModuleNotFoundError: kanjiapp_pipeline.jmdict`.

- [ ] **Step 4: Implementasi.**
  - `parse_jmdict`: pakai `ET.iterparse` dan `el.clear()`. `written` diambil dari keb pertama, atau reb pertama kalau tidak ada keb. `reading` dari reb pertama. `variants` berisi keb dan reb lain, digabung `"; "`. `meaning_en` berisi gloss per sense yang digabung `"; "`, lalu antar-sense digabung `" / "`. `common` bernilai True kalau ada `ke_pri` atau `re_pri` di `{news1, ichi1, spec1, gai1}`.
  - `merge_jmdict`: buang ID di `taken_ids`. ID yang sama digabung: `meaning_en` disambung `" / "`, `common` di-OR, `variants` dari entri pertama.
  - `load_pipeline_data` mengisi `jm = merge_jmdict(parse_jmdict(raw/"JMdict_e.gz"), {v.id for v in vocab})`.
  - **Bacaan utama N1:** untuk kanji level 1 yang tidak muncul di `written` kata JLPT mana pun, hasil `primary_readings` diganti dengan `primary_readings(those_n1, [Vocab(w.id, w.written, w.reading, 0, w.meaning_en, "") for w in jm if w.common], all_kanji)`.
  - `_write`: kata JLPT mendapat `common=1`. Kata JM ditulis dengan `level=0`, `in_path=0`, `learn_order=NULL`, `romaji=to_romaji(kata_to_hira(reading))`, dan `common`. `vocab_kanji` diisi karakter kanji (bukan 々) yang ada di tabel `kanji`. `vocab_fts` sama seperti kata JLPT.
  - `report.py`: tambahkan `- Kata JMdict: {n} (umum {m})` dan `- Kanji di kata JMdict yang tidak ada di KANJIDIC2: {daftar}` (R1).

- [ ] **Step 5: Jalankan semua test pipeline.** Diharapkan: semua LULUS.

- [ ] **Step 6: Commit.** `git commit -m "feat(pipeline): semua kata JMdict masuk tabel vocab di luar jalur"`

---

### Task 3: Pipeline, font

**Files:**
- Modify: `pipeline/kanjiapp_pipeline/fonts.py`
- Test: `pipeline/tests/test_fonts.py`

**Interfaces:**
- Produces: `charset(db)` dan `kanji_charset(db)` dengan aturan baru.
  - `charset` mengambil kanji `level > 0`, komponen, bacaan kanji jalur, dan teks `vocab.written`, `vocab.reading`, serta pengecoh.
  - `kanji_charset` mengambil kanji `level > 0`, komponen, dan karakter kanji di `vocab.written`.

- [ ] **Step 1: Tulis test yang gagal:**

```python
def test_charsets_skip_rare_kanji_not_in_any_word(tmp_path, fixtures):
    (tmp_path / "none").mkdir()
    build_content_db(tmp_path / "c.db", fixtures, tmp_path / "none", 1)
    for cs in (charset(tmp_path / "c.db"), kanji_charset(tmp_path / "c.db")):
        assert "凪" in cs and "朝" in cs and "一" in cs   # 凪/朝 dari kata 朝凪
        assert "鬱" in cs                                  # dari kata 鬱々
    # kanji level 0 tanpa kata: tambahkan '亀' (level 0) ke fixture KANJI di Step 1 test ini
    assert "亀" not in charset(tmp_path / "c.db") and "亀" not in kanji_charset(tmp_path / "c.db")
```

  Tambahkan `"亀": (11, None, None, ["キ"], ["かめ"], ["turtle"])` dan KRAD `"亀 : 亀"` ke fixture.

- [ ] **Step 2: Jalankan.** Diharapkan: GAGAL di `"亀" not in ...`.
- [ ] **Step 3: Implementasi.** Ubah kueri SQL di kedua fungsi sesuai Interfaces.
- [ ] **Step 4: Jalankan semua test pipeline.** Diharapkan: LULUS.
- [ ] **Step 5: Commit.** `git commit -m "feat(pipeline): subset font mencakup kanji jalur dan semua kata JMdict"`

---

### Task 4: Data nyata dan aset aplikasi

**Files:**
- Generated (gitignored): `data/raw/JMdict_e.gz`, `build/content.db`, `build/report.md`, `build/fonts/*`, `app/assets/*`
- Modify: `app/lib/presentation/about/about_screen.dart` (sumber JMdict)

- [ ] **Step 1:** Unduh dan build: `cd pipeline && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline fetch && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline build`. Diharapkan: exit 0, "0 pelanggaran" (tidak ada daftar pelanggaran).
- [ ] **Step 2:** Baca `build/report.md`. Catat di ledger: jumlah kanji per level (harapan N1 = 1.232), jumlah kanji di luar jalur, jumlah kata JMdict, dan karakter yang dilewati (harapan 仝, 靑). Kalau N1 bukan 1.232, catat sebagai ruling dan pakai angka sebenarnya di Task 6.
- [ ] **Step 3:** `.venv/Scripts/python -X utf8 -m kanjiapp_pipeline fonts && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline app`. Catat ukuran `content.db` dan font.
- [ ] **Step 4:** Tambahkan entri ke `_sources` di `about_screen.dart`, setelah KANJIDIC2:

```dart
  (
    'JMdict',
    'Electronic Dictionary Research and Development Group (EDRDG), lisensi CC BY-SA 4.0. '
        'Sumber kata dan arti Inggris untuk kata di luar daftar JLPT.',
  ),
```

- [ ] **Step 5:** Jalankan `cd app && flutter test`. Kegagalan karena data berubah (pengecoh 一, total level) **diharapkan**. Catat daftarnya untuk Task 5 dan 6, jangan diperbaiki di sini.
- [ ] **Step 6: Commit.** `git commit -m "feat(app): atribusi JMdict di halaman Tentang"`

---

### Task 5: Infrastruktur test aplikasi

**Files:**
- Modify: `app/test/support/test_db.dart`, `app/test/data/backup_test.dart`

- [ ] **Step 1:** `openTestDb` meng-ATTACH `File('assets/content.db')` langsung, tanpa menyalin dan tanpa membuat folder sementara (R4). Lakukan hal yang sama di `setUp` `backup_test.dart`.
- [ ] **Step 2:** Jalankan `flutter test test/data test/domain`. Diharapkan: hasil sama dengan Task 4 Step 5, dengan tambahan durasi suite lebih pendek. Catat durasinya.
- [ ] **Step 3: Commit.** `git commit -m "test(app): content.db test dipasang langsung, tidak disalin per test"`

---

### Task 6: Repository konten, jalur, dan pencarian

**Files:**
- Modify: `app/lib/domain/entities/kanji_detail.dart` (`learnOrder` → `int?`), `app/lib/data/repositories/drift_content_repository.dart`
- Test: `app/test/data/content_repo_test.dart`, `app/test/domain/planner_test.dart`

**Interfaces:**
- Produces: `KanjiDetail.learnOrder` bertipe `int?` (null untuk level 0). Tidak ada method baru.

- [ ] **Step 1: Tulis test yang gagal** di `content_repo_test.dart`:

```dart
test('kanji level 0 tidak pernah jadi kartu baru sendiri, tapi bisa lewat prioritas', () async {
  final all = await repo.nextNewCards(5000, priority: const [], pending: const []);
  expect(all, hasLength(2211)); // N5–N1; sesuaikan dengan angka Task 4 kalau ada ruling
  expect(all, isNot(contains('kanji:凪')));
  expect(await repo.nextNewCards(1, priority: const ['凪'], pending: const []), ['kanji:凪']);
});

test('progres level hanya N5–N1 dan tidak menghitung kartu kanji level 0', () async {
  final srs = Srs(fuzz: false), now = DateTime(2026, 12, 18, 10);
  final c = srs.newCard('kanji:凪', now.toUtc());
  await u.recordReview(srs.review(c, Grade.ingat, now).card, Grade.ingat, at: now, durationMs: 1, isFirst: true);
  final p = await repo.levelProgress();
  expect(p.keys, [5, 4, 3, 2, 1]);
  expect(p.values.fold(0, (a, l) => a + l.introduced), 0);
  expect((await u.dueCards(now.add(const Duration(days: 30)))).map((c) => c.cardId), contains('kanji:凪'));
});

test('detail 凪: level 0, learnOrder null, arti Inggris', () async {
  final d = (await repo.detail('凪', user: u))!;
  expect((d.level, d.learnOrder), (0, null));
  expect(d.meaningEn, contains('lull'));
});

test('kamus menemukan 凪 dan 朝凪', () async {
  expect((await repo.search('凪', user: u)).map((d) => d.literal), ['凪']);
  expect((await repo.searchVocab('朝凪', user: u)).first.id, '朝凪|あさなぎ');
  expect((await repo.searchVocab('asanagi', user: u)).map((e) => e.id), contains('朝凪|あさなぎ'));
});

test('urutan kata: jalur dulu, lalu kata umum', () async {
  final ids = (await repo.searchVocab('人', user: u)).map((e) => e.id).toList();
  expect(ids, hasLength(50));
  final rows = {for (final r in await db.customSelect('SELECT id, in_path, common FROM content.vocab WHERE id IN (${List.filled(ids.length, '?').join(',')})', variables: [for (final i in ids) Variable.withString(i)]).get()) r.read<String>('id'): (r.read<int>('in_path'), r.read<int>('common'))};
  final keys = [for (final i in ids) rows[i]!];
  expect(keys, orderedEquals([...keys]..sort((a, b) => a.$1 != b.$1 ? b.$1 - a.$1 : (a.$1 == 1 ? 0 : b.$2 - a.$2))));
});

test('kecepatan pencarian di PC (R2)', () async {
  for (final q in ['人', 'k', '休み', 'asa']) {
    final sw = Stopwatch()..start();
    await (repo.search(q, user: u), repo.searchVocab(q, user: u)).wait;
    // ignore: avoid_print
    print('cari "$q": ${sw.elapsedMilliseconds} ms');
    expect(sw.elapsedMilliseconds, lessThan(500));
  }
});
```

  Di `planner_test.dart`, `levelTotals` menjadi `{5: 79, 4: 166, 3: 367, 2: 367, 1: 1232}`.

- [ ] **Step 2: Jalankan.** Perintah: `flutter test test/data/content_repo_test.dart test/domain/planner_test.dart`. Diharapkan: GAGAL. Kanji level 0 ikut di `nextNewCards`, kunci level memuat 0, dan `detail('凪')` crash karena `learn_order` NULL.

- [ ] **Step 3: Implementasi** di `drift_content_repository.dart`:
  - `_nextKanji`: bagian non-prioritas memakai `learn_order IS NOT NULL`.
  - `_activeLevel`, `levelProgress`, dan `levelTotals` memakai `WHERE level > 0` (untuk `levelProgress`: `k.level > 0`).
  - `detail()`: `readNullable<int>('learn_order')`.
  - FTS kanji `ORDER BY k.learn_order IS NULL, k.learn_order, k.freq IS NULL, k.freq LIMIT 300`.
  - `_rankByPrimary`: urutkan dengan kunci (primer, `learn_order` null terakhir, `freq` null terakhir, literal); kolom `k.freq` ikut di-select.
  - `searchVocab` berinput kanji memakai `v.id IN (SELECT vocab_id FROM content.vocab_kanji WHERE literal = ?) AND v.written LIKE '%' || ? || '%'`. Parameter pertama adalah karakter kanji pertama input (`kanjiChars(text).first`).
  - Urutan `searchVocab`: `ORDER BY v.in_path DESC, v.learn_order, v.common DESC, v.level DESC, v.id`.

- [ ] **Step 4: Perbaiki test lama yang gagal karena data** (daftar dari Task 4 Step 5). Misalnya pengecoh 一: ganti nilai harapan dengan keluaran baru dari `content.db` dan pastikan bukan jawaban sah. Setiap perubahan nilai harapan dicatat di ledger.

- [ ] **Step 5: Jalankan** `flutter test` dan `flutter analyze`. Diharapkan: semua LULUS. Angka "kecepatan pencarian" dicatat di ledger.

- [ ] **Step 6: Commit.** `git commit -m "feat(app): jalur belajar N5–N1, kanji level 0 hanya lewat prioritas, pencarian kamus lengkap"`

---

### Task 7: Pesan karakter yang tidak ada di kamus

**Files:**
- Modify: `app/lib/presentation/dictionary/dictionary_controller.dart`, `widgets/dictionary_results_list.dart`
- Test: `app/test/ui/dictionary_test.dart`, `app/test/presentation/dictionary_controller_test.dart`

**Interfaces:**
- Produces: `DictionaryResults({required kanji, required vocab, this.missing = const []})` dengan `final List<String> missing`. `isEmpty` bernilai true hanya kalau ketiganya kosong.

- [ ] **Step 1: Tulis test yang gagal** (widget, data nyata):

```dart
testWidgets('kanji yang tidak ada di data diberi pesan, yang ada tetap tampil', (tester) async {
  // buka tab Kamus seperti test lain di file ini, lalu ketik:
  await tester.enterText(find.byType(TextField), '朝仝');
  await settle(tester);
  expect(find.text('仝 tidak ada di data kamus.'), findsOneWidget);
  expect(find.byType(KanjiResultTile), findsOneWidget); // 朝
});
```

- [ ] **Step 2: Jalankan.** Diharapkan: GAGAL, pesan tidak ditemukan.
- [ ] **Step 3: Implementasi.**
  - Controller: `missing = [for (final ch in kanjiChars(q).toSet()) if (!kanji.any((d) => d.literal == ch)) ch]`.
  - List: baris teks `'$ch tidak ada di data kamus.'` dengan `context.mutedStyle`, padding 16/12, di atas bagian Kanji.
- [ ] **Step 4: Jalankan** `flutter test test/ui/dictionary_test.dart test/presentation`. Diharapkan: LULUS.
- [ ] **Step 5: Commit.** `git commit -m "feat(app): kamus memberi pesan untuk kanji yang tidak ada di data"`

---

### Task 8: Label di luar jalur dan N1 di layar

**Files:**
- Modify:
  - `app/lib/presentation/kanji_detail/widgets/detail_header.dart`
  - `app/lib/presentation/vocab_detail/vocab_detail_screen.dart`
  - `app/lib/presentation/dictionary/widgets/kanji_result_tile.dart`
  - `app/lib/presentation/shared/widgets/vocab_tile.dart`
  - `app/lib/presentation/home/widgets/level_status.dart`
- Test: `app/test/ui/vocab_detail_test.dart`, `app/test/ui/dictionary_test.dart`, `app/test/ui/layout_test.dart`, `app/test/ui/home_screen_test.dart`

**Teks pasti:**
- Kepala detail kanji level 0: `'di luar jalur belajar · ${d.strokes} coretan'`. Level 1–5 tetap `'N${d.level} · …'`.
- Detail kata level 0: hanya `'di luar jalur belajar'`, tanpa teks `N0`.
- Baris hasil kamus (kanji dan kata) level 0: tidak ada teks level sama sekali.
- `LevelStatus` saat semua diperkenalkan: `'Semua kanji N5 sampai N1 sudah diperkenalkan.'`.

- [ ] **Step 1: Tulis test yang gagal:**
  - `vocab_detail_test`: membuka `VocabDetailScreen('朝凪|あさなぎ')` → `find.text('di luar jalur belajar')` satu, `find.text('N0')` tidak ada, `find.text('Kata ini hanya ada di kamus, tidak masuk jalur belajar.')` satu.
  - `vocab_detail_test`: membuka `VocabDetailScreen('ありがとう|ありがとう')` → tampil tanpa exception (`tester.takeException()` null), tanpa baris kanji.
  - `dictionary_test`: cari `凪` lalu buka detail → `find.text('di luar jalur belajar · 6 coretan')` satu, tombol `Tambahkan ke hafalan` ada. Di daftar hasil `find.text('N0')` tidak ada.
  - `layout_test` (320 × 568, teks 1,3×, terang dan gelap):
    - detail 凪 dan detail 朝凪 digulir sampai bawah tanpa overflow;
    - hasil kamus untuk kata JMdict ber-kanji dengan `meaning_en` terpanjang dari `SELECT id FROM content.vocab WHERE level = 0 AND written GLOB '*[一-龯]*' ORDER BY length(meaning_en) DESC LIMIT 1`, termasuk detailnya.
- [ ] **Step 2: Jalankan.** Diharapkan: GAGAL (`N0` tampil, teks label tidak ada).
- [ ] **Step 3: Implementasi** teks pasti di atas. Widget tetap kecil, tanpa helper baru kecuali `levelText(int level)` kalau dipakai di 2+ tempat.
- [ ] **Step 4: Jalankan** `flutter test` dan `flutter analyze`. Diharapkan: semua LULUS.
- [ ] **Step 5: Commit.** `git commit -m "feat(app): label di luar jalur belajar untuk kanji dan kata kamus, N1 di status level"`

---

### Task 9: Terjemahan Indonesia kanji N1

**Files:**
- Create: `data/translations/id/kanji_n1_001.json` … `kanji_n1_007.json`, dan `component_003.json` kalau ada komponen baru

- [ ] **Step 1:** `cd pipeline && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline todo`. Diharapkan: file todo kanji hanya berisi kanji N1 yang belum diterjemahkan, ditambah komponen baru kalau ada.
- [ ] **Step 2:** Terjemahkan per batch maksimal 200 entri dengan format `{"id", "meaning_id", "perlu_cek"}`. Aturannya:
  - arti pendek, dipisah koma;
  - tanpa em dash;
  - `perlu_cek: true` kalau ragu.
  
  Simpan sebagai `kanji_n1_00N.json`. Jangan memakai nama `kanji_005.json` dan seterusnya, karena nama itu sudah dipakai.
- [ ] **Step 3:** Setelah tiap batch, jalankan `build`. Diharapkan: 0 pelanggaran dan jumlah "Kanji tanpa meaning_id" di report turun. Commit per 1–2 batch: `git commit -m "content(translations): kanji N1 00N"`.
- [ ] **Step 4:** Setelah batch terakhir, jalankan `fonts` dan `app`, lalu `flutter test`. Diharapkan: report menunjukkan "Kanji tanpa meaning_id: 0", dan test LULUS.

---

### Task 10: Gate antislop, APK, dan review

- [ ] **Step 1:** Tulis `anti-slop/gate-app-tahap3-bagian1.md` dengan format seperti `gate-app-tahap2.md`. Layar yang diperiksa: kamus (pesan, hasil level 0), detail kanji level 0, detail kata JMdict, status level N1, dan Tentang. Wajib: `grep "—" lib` kosong, layout_test hijau, dan kontras tidak berubah.
- [ ] **Step 2:** `cd app && flutter build apk --release`. Diharapkan: sukses dan ditandatangani `CN=Kanji` (cek `apksigner verify --print-certs`). Catat ukurannya (perkiraan spec ±90 MB).
- [ ] **Step 3:** Review seluruh branch (self-review, tanpa subagent) terhadap spec dan Review Focus. Temuan Critical/Important diperbaiki dengan test merah lalu hijau.
- [ ] **Step 4: Commit** laporan gate. `git commit -m "docs: gate antislop tahap 3 bagian 1"`
