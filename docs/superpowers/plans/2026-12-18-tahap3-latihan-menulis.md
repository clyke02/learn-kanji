# Latihan Menulis Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Kanji bisa dilatih tulis per goresan (animasi, jiplak, samar, kosong) dengan urutan dan arah yang dicek, dari pengenalan kanji baru dan detail kanji.

**Architecture:** Pipeline membaca KanjiVG, menormalkan tiap path menjadi `M`/`C` absolut, dan menulis tabel `kanji_stroke`. Aplikasi membaca path itu lewat `ContentRepository`. Domain Dart murni mem-parse path, me-resample, dan menilai goresan. Layar GetX menggambar dengan `Path` Flutter.

**Tech Stack:** Python 3.11 (sqlite3, xml.etree), Flutter 3.50, drift 2.35.4 (raw SQL ke skema `content`), GetX.

**Spec:** `docs/superpowers/specs/2026-12-18-tahap3-latihan-menulis-design.md`

## Global Constraints

- Sumber: KanjiVG `r20260714`, `https://github.com/KanjiVG/kanjivg/releases/download/r20260714/kanjivg-20260714.xml.gz`, disimpan sebagai `data/raw/kanjivg.xml.gz`. Lisensi CC BY-SA 3.0, atribusi di Tentang.
- Format path tersimpan: `M{x},{y}` lalu ` C{x1},{y1} {x2},{y2} {x},{y}` per segmen. Angka dibulatkan 2 desimal tanpa nol di belakang, dan `-0` ditulis `0`.
- Koordinat 0–109. `T = 16`, selisih urutan `3`, resample 24 titik.
- Tidak ada dependensi baru di aplikasi.
- Teks UI persis seperti di spec 3.2.
- Semua teks dan komentar dalam bahasa Indonesia. Layar sekitar 100 baris atau kurang. Navigasi lewat `context.push`.
- Pertahankan line ending tiap file (`git ls-files --eol`). File CRLF tetap CRLF.
- Tanpa trailer `Co-Authored-By`. Tidak push, tidak merge.

## Review Focus

1. Input jari asli: banyak titik rapat, kecepatan tidak rata, dan sedikit getaran. Penilaian harus tetap menerima goresan benar, karena resample memakai panjang lintasan, bukan indeks titik. Test: goresan bergetar di Task 2.
2. Jari kedua menyentuh saat menulis: hanya pointer pertama yang dicatat. Test di Task 4.
3. Gestur dibatalkan sistem (`PointerCancel`): goresan dibuang tanpa pesan. Test di Task 4.
4. Goresan pengait atau lengkung yang awal dan akhirnya berdekatan (乙, 了): arah terbalik tetap terdeteksi. Test di Task 2, dengan lengkung sintetis.
5. Kembali dari layar latihan ke sesi tidak mengubah langkah sesi. Test di Task 5.

---

### Task 1: Pipeline, normalisasi dan parser KanjiVG

**Files:**
- Create: `pipeline/kanjiapp_pipeline/strokes.py`
- Test: `pipeline/tests/test_strokes.py`

**Interfaces:**
- Produces:
  - `normalize_path(d: str) -> str`. Path SVG KanjiVG (`M m C c S s`, koordinat berulang tanpa huruf) menjadi format Global Constraints. Melempar `ValueError` untuk perintah lain, `M` kedua, atau jumlah angka yang tidak pas.
  - `parse_kanjivg(path: Path) -> dict[str, list[str]]`. Kunci adalah karakter dari id `kvg:kanji_XXXXX`; id dengan akhiran varian `-...` dilewati. Isinya `d` mentah, urut menurut nomor `-sN`.

- [ ] **Step 1: Write the failing tests**

```python
def test_normalize_absolute_cubic():
    assert normalize_path("M54.5,15.79C54.5,21.86 54.21,71.28 54.21,76.34") == \
        "M54.5,15.79 C54.5,21.86 54.21,71.28 54.21,76.34"

def test_normalize_relative_and_repeated():
    # c berulang tanpa huruf: dua segmen, masing-masing relatif ke ujung segmen sebelumnya
    assert normalize_path("M10,10c1,0 2,0 3,0 1,1 2,2 3,3") == \
        "M10,10 C11,10 12,10 13,10 C14,11 15,12 16,13"

def test_normalize_smooth_reflects_previous_control():
    # S: titik kontrol 1 = pantulan kontrol 2 sebelumnya (12,10) terhadap (13,10) = (14,10)
    assert normalize_path("M10,10C11,10 12,10 13,10S16,12 17,13") == \
        "M10,10 C11,10 12,10 13,10 C14,10 16,12 17,13"
    assert normalize_path("M10,10c1,0 2,0 3,0s3,2 4,3") == \
        "M10,10 C11,10 12,10 13,10 C14,10 16,12 17,13"

def test_normalize_smooth_without_previous_cubic_uses_current_point():
    assert normalize_path("m5,5s1,1 2,2") == "M5,5 C5,5 6,6 7,7"

def test_normalize_number_forms():
    # ".5" dan "1.5.5" (dua angka), pembulatan 2 desimal, -0 jadi 0
    assert normalize_path("M1.5.5c-0.001,0 .333,0 1,0") == "M1.5,0.5 C1.5,0.5 1.83,0.5 2.5,0.5"

@pytest.mark.parametrize("d", ["M1,1L2,2", "M1,1C1,1 2,2", "M1,1C1,1 2,2 3,3M4,4C4,4 5,5 6,6"])
def test_normalize_rejects_unsupported(d):
    with pytest.raises(ValueError):
        normalize_path(d)

def test_parse_kanjivg_orders_strokes_and_skips_variants(tmp_path):
    # tulis xml.gz mini: 十 dengan s2 sebelum s1 di dokumen, plus id varian kvg:kanji_05341-Kaisho
    ...
    assert parse_kanjivg(p) == {"十": ["M1,1c0,0 1,1 2,2", "M3,3c0,0 1,1 2,2"]}
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd pipeline && .venv/Scripts/python -m pytest tests/test_strokes.py -q`
Expected: FAIL (`ModuleNotFoundError: kanjiapp_pipeline.strokes`)

- [ ] **Step 3: Implement `strokes.py`**

Tokenisasi pakai `re.findall(r"[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)", d)`. Huruf di luar `MmCcSs` memicu `ValueError`. Simpan titik saat ini dan kontrol kedua terakhir untuk `S`/`s`.

- [ ] **Step 4: Run to verify they pass**

Run: `cd pipeline && .venv/Scripts/python -m pytest tests/test_strokes.py -q`
Expected: PASS

- [ ] **Step 5: Normalize every path in the real file**

Run: `cd pipeline && .venv/Scripts/python -X utf8 -c "from pathlib import Path; from kanjiapp_pipeline.strokes import *; d=parse_kanjivg(Path('../data/raw/kanjivg.xml.gz')); print(len(d), sum(len([normalize_path(p) for p in v]) for v in d.values()))"`
Expected: `6703` plus jumlah goresan, tanpa exception. Kalau ada `ValueError`, bentuk itu ditangani dulu dengan test baru.

- [ ] **Step 6: Commit**

`git commit -m "feat(pipeline): parser dan normalisasi path goresan KanjiVG"`

### Task 2: Pipeline, tabel `kanji_stroke`, pemeriksaan, laporan

**Files:**
- Modify:
  - `pipeline/kanjiapp_pipeline/sources.py`
  - `build_db.py` (skema, `PipelineData.strokes`, `_write`)
  - `checks.py`
  - `report.py`
- Modify (fixture): `pipeline/tests/make_fixtures.py`. `write_all(..., kanjivg: dict[str, int] | None = None)`:
  - Default: semua kunci `KANJI` kecuali 鬱, dengan jumlah goresan dari `KANJI`.
  - Path sintetis ke-i: `M{10+i},10c0,20 0,40 0,60`.
- Test: `pipeline/tests/test_build.py`

**Interfaces:**
- Consumes: `normalize_path`, `parse_kanjivg` (Task 1).
- Produces:
  - Tabel `kanji_stroke(literal, pos, path)` sesuai spec 2, `pos` mulai 1.
  - Hanya untuk kanji yang ditulis ke tabel `kanji`.

- [ ] **Step 1: Write the failing tests**

```python
def test_build_kanji_strokes(built):  # pakai pola fixture build yang sudah ada
    rows = conn.execute("SELECT pos, path FROM kanji_stroke WHERE literal='人' ORDER BY pos").fetchall()
    assert rows == [(1, "M10,10 C10,30 10,50 10,70"), (2, "M11,10 C11,30 11,50 11,70")]
    assert conn.execute("SELECT count(*) FROM kanji_stroke WHERE literal='鬱'").fetchone() == (0,)

def test_checks_path_kanji_without_or_with_wrong_strokes(tmp_path):
    # kanjivg tanpa 木 dan dengan 一 bergoresan 2
    assert "木: tidak punya data goresan" in result.violations
    assert "一: goresan KanjiVG 2, KANJIDIC2 1" in result.violations

def test_report_counts_strokes(...):
    assert "Kanji dengan data goresan: 13 (jalur 11)" in report  # sesuaikan dengan jumlah kanji jalur di fixture
```

- [ ] **Step 2: Run to verify they fail**

Run: `cd pipeline && .venv/Scripts/python -m pytest tests/test_build.py -q`
Expected: FAIL (tabel `kanji_stroke` belum ada)

- [ ] **Step 3: Implement**

- **Skema:** tambahkan `kanji_stroke ... WITHOUT ROWID`.
- **`load_pipeline_data`:** `d.strokes = {k: [normalize_path(p) for p in ps] for k, ps in parse_kanjivg(raw/"kanjivg.xml.gz").items() if k in all_kanji}`.
- **`_write`:** isi `kanji_stroke` di loop `rows`.
- **`run_checks`:**
  - `{k}: tidak punya data goresan`, untuk level > 0.
  - `{k}: goresan KanjiVG {n}, KANJIDIC2 {m}`, untuk level > 0.
  - `{k}: path goresan {pos} tidak dinormalisasi`, dicek dengan regex format ke semua baris.
- **Laporan:** baris `Kanji dengan data goresan: {semua} (jalur {level>0})`.
- **`SOURCES`:** tambahkan `kanjivg.xml.gz`.

- [ ] **Step 4: Run whole pipeline suite**

Run: `cd pipeline && .venv/Scripts/python -m pytest -q`
Expected: semua lulus

- [ ] **Step 5: Real build and app assets**

Run: `cd pipeline && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline build && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline app`
Expected:
- 0 pelanggaran.
- Laporan berisi `Kanji dengan data goresan: 6417 (jalur 2211)`.
- `app/assets/content.db` ter-update.

- [ ] **Step 6: Commit**

`git commit -m "feat(pipeline): tabel kanji_stroke dari KanjiVG, diperiksa untuk kanji jalur"`

### Task 3: Domain, path goresan dan penilai goresan

**Files:**
- Create:
  - `app/lib/domain/entities/stroke.dart`
  - `app/lib/domain/services/stroke_checker.dart`
- Modify: `app/lib/domain/entities/entities.dart` (export)
- Test: `app/test/domain/stroke_test.dart`

**Interfaces:**
- Produces:
  ```dart
  typedef Pt = Point<double>; // dart:math
  class Cubic { const Cubic(this.p0, this.c1, this.c2, this.p3); final Pt p0, c1, c2, p3; Pt at(double t); }
  class Stroke {
    const Stroke(this.segments);
    factory Stroke.parse(String path); // format Global Constraints; FormatException kalau lain
    final List<Cubic> segments;
    Pt get start; Pt get end;
    List<Pt> polyline({int perSegment = 16});
  }
  List<Pt> resample(List<Pt> line, int n); // n titik berjarak sama sepanjang lintasan
  double pathLength(List<Pt> line);

  sealed class StrokeVerdict { const StrokeVerdict(); }
  class StrokeAccepted extends StrokeVerdict {}
  class StrokeReversed extends StrokeVerdict {}
  class StrokeWrongOrder extends StrokeVerdict { const StrokeWrongOrder(this.actual); final int actual; } // indeks 0-based
  class StrokeMismatch extends StrokeVerdict {}
  class StrokeIgnored extends StrokeVerdict {} // < 2 titik atau panjang < 1
  const strokeTolerance = 16.0, orderMargin = 3.0, samplePoints = 24;
  StrokeVerdict checkStroke(List<Pt> drawn, List<Stroke> reference, int expected);
  ```

- [ ] **Step 1: Write the failing tests**

Goresan sintetis memakai garis lurus sebagai kubik: `line(a, b) => Stroke([Cubic(a, a, b, b)])`.
- `十 = [line((12,51),(97,46)), line((52,12),(54,99))]`.

Kasus uji:
- **Parse:** `Stroke.parse('M10,10 C10,20 10,30 10,40')` → `start == Pt(10,10)`, `end == Pt(10,40)`, 1 segmen. `Stroke.parse('M1,1 L2,2')` melempar `FormatException`.
- **Resample:** `resample([Pt(0,0), Pt(10,0), Pt(30,0)], 4)` → x ≈ `[0, 10, 20, 30]`.
- **Pemeriksa:**
  - Mendatar 12→97 dengan expected 0 → `StrokeAccepted`.
  - Mendatar 97→12 → `StrokeReversed`.
  - Tegak dulu → `StrokeWrongOrder(1)`.
  - Diagonal (12,12)→(97,99) → `StrokeMismatch`.
  - Satu titik → `StrokeIgnored`.
- **Getaran (Review Focus 1):** goresan mendatar 200 titik dengan offset y ±3 dan jarak titik tidak rata → `StrokeAccepted`.
- **Sejajar berdekatan:** tiga mendatar di y=30, 36, 42; goresan di y=37.5 dengan expected 1 → `StrokeAccepted`; goresan tepat di y=42 dengan expected 1 → `StrokeWrongOrder(2)`.
- **Lengkung kait (Review Focus 4):** lengkung `Cubic((20,20),(90,20),(90,90),(25,30))` digambar terbalik → `StrokeReversed`.

- [ ] **Step 2: Run to verify they fail**

Run: `cd app && flutter test test/domain/stroke_test.dart`
Expected: FAIL (file `stroke.dart` belum ada)

- [ ] **Step 3: Implement** sesuai spec 4. `checkStroke` hanya membandingkan goresan dengan indeks ≥ `expected`.

- [ ] **Step 4: Run to verify they pass**

Run: `cd app && flutter test test/domain/stroke_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

`git commit -m "feat(app): path goresan dan penilai urutan serta arah goresan"`

### Task 4: Data dan layar latihan menulis

**Files:**
- Modify:
  - `app/lib/domain/repositories/content_repository.dart` (tambah `strokePaths`)
  - `drift_content_repository.dart`
  - `kanji_detail.dart` (`hasStrokes`)
- Create:
  - `app/lib/presentation/writing/writing_controller.dart`
  - `writing_screen.dart`
  - `widgets/writing_mode_bar.dart`
  - `widgets/writing_pad.dart`
  - `widgets/stroke_painter.dart`
- Test:
  - `app/test/data/content_repo_test.dart`
  - `app/test/ui/writing_test.dart`

**Interfaces:**
- Consumes: `Stroke`, `checkStroke`, `StrokeVerdict` (Task 3); tabel `kanji_stroke` (Task 2).
- Produces:
  - `Future<List<String>> strokePaths(String literal)`, urut `pos`; kosong kalau tidak ada.
  - `KanjiDetail.hasStrokes` (`required bool`), lewat `EXISTS` di kueri `detail`.
  - `WritingScreen(String literal)`.
  - `enum WritingMode { urutan, jiplak, samar, kosong }`.
  - Key test: `Key('writing-pad')` untuk area sentuh, `Key('writing-canvas')` untuk `CustomPaint` dengan `StrokePainter` yang punya field `int? hint`.

- [ ] **Step 1: Write the failing tests**

- **Repo (`content.db` asli):**
  - `strokePaths('十')` berisi 2 path yang diawali `M`.
  - `detail('十').hasStrokes == true`.
  - Untuk kanji level 0 tanpa data KanjiVG, `strokePaths` kosong dan `hasStrokes == false`. Kanjinya dicari dulu dengan kueri ke `content.db` dan ditulis di test.
- **UI (`writing_test.dart`):** helper `draw(tester, List<Offset> kvg)` memetakan titik KanjiVG ke kotak lewat `getTopLeft`/`getSize` dari `writing-pad`, lalu memakai `startGesture`, `moveTo` per titik, `up`.
  - Dibuka: teks `Perhatikan urutan dan arah goresan.`. Ketuk `Mulai menulis` → `Tulis di atas kanji abu-abu.`.
  - Langkah Kosong pada 十:
    - tegak dulu → `Itu goresan ke-2. Sekarang goresan ke-1.`;
    - mendatar → `Goresan 1 dari 2`;
    - tegak → `Selesai, 1 kali salah.` dan tombol `Selesai`.
  - Mendatar dari kanan → `Arah goresan ke-1 terbalik.`
  - Dua kali diagonal → `Belum pas dengan goresan ke-1. Coba lagi.` dan `painter.hint == 0`.
  - `Ulangi` mengosongkan: status kembali `Goresan 0 dari 2`.
  - Jari kedua di tengah goresan diabaikan, dan goresan pertama tetap dinilai (Review Focus 2).
  - `PointerCancel` (`gesture.cancel()`) membuang goresan: status tidak berubah dan tanpa pesan (Review Focus 3).
  - Setelah Jiplak selesai, tombol `Lanjut ke Samar` pindah ke langkah Samar.

- [ ] **Step 2: Run to verify they fail**

Run: `cd app && flutter test test/data/content_repo_test.dart test/ui/writing_test.dart`
Expected: FAIL (metode dan layar belum ada)

- [ ] **Step 3: Implement**

- **Controller (`GetxController`, `AsyncLoader`):**
  - `state: Rx<AsyncState<List<Stroke>>>`.
  - `mode`, `done`, `misses`, `missesHere`, `message`.
  - `submit(List<Pt>)`, `setMode`, `reset`.
- **Pad:**
  - `Listener` hanya mencatat pointer pertama, dan membuang goresan saat `onPointerCancel`.
  - Di atasnya `GenkoBox('', size: s)` dengan `CustomPaint` di atasnya.
  - Animasi Urutan memakai `AnimationController` di state pad: 250 ms + 6 ms per satuan panjang, jeda 150 ms. Gambar parsial lewat `PathMetric.extractPath`. Nomor goresan muncul di dekat titik awal.
- **Warna:** sesuai spec 3.3.
- **Ukuran kotak:** `min(lebar − 48, tinggi × 0,5)`. Teks dan tombol di bawahnya ada di `ListView`.

- [ ] **Step 4: Run to verify they pass**, plus `flutter analyze`

Run: `cd app && flutter test test/data/content_repo_test.dart test/ui/writing_test.dart && flutter analyze`
Expected: PASS, `No issues found!`

- [ ] **Step 5: Commit**

`git commit -m "feat(app): layar latihan menulis dengan animasi, jiplak, samar, dan kotak kosong"`

### Task 5: Pintu masuk, atribusi, dan layout

**Files:**
- Modify:
  - `app/lib/presentation/kanji_detail/kanji_detail_screen.dart`
  - `app/lib/presentation/session/widgets/lesson_view.dart`
  - `app/lib/presentation/about/about_screen.dart` (CRLF)
- Test:
  - `app/test/ui/dictionary_test.dart`
  - `app/test/ui/session_screen_test.dart`
  - `app/test/ui/layout_test.dart`
  - test Tentang yang sudah ada

**Interfaces:**
- Consumes: `WritingScreen`, `KanjiDetail.hasStrokes` (Task 4).

- [ ] **Step 1: Write the failing tests**

- **Detail:**
  - Detail 休 menampilkan `Latihan menulis`. Mengetuknya membuka layar dengan `Perhatikan urutan dan arah goresan.`
  - Detail kanji level 0 tanpa data (dari Task 4) tidak punya tombol itu.
- **Sesi:**
  - Pengenalan 日 menampilkan `Latihan menulis`.
  - Membukanya lalu kembali → tetap `Kanji baru 1 / 1`, dan teks mnemonik yang sudah diketik tetap ada (Review Focus 5).
- **Tentang:** memuat `KanjiVG`.
- **Layout:** layar latihan 休 di 320 × 568, teks 1,3×, terang dan gelap, keempat langkah, tanpa overflow.

- [ ] **Step 2: Run to verify they fail**

Run: `cd app && flutter test test/ui`
Expected: FAIL pada test baru

- [ ] **Step 3: Implement**

- **Tombol detail:** `OutlinedButton` "Latihan menulis" di atas "Edit arti dan bacaan", kalau `d.hasStrokes`.
- **Tombol pengenalan:** di `LessonView`, setelah baris "Mirip", sebelum mnemonik, kalau `detail.hasStrokes`.
- **Tentang:** entri `KanjiVG`, berisi "Ulrich Apel dan kontributor KanjiVG, lisensi CC BY-SA 3.0. Sumber bentuk, urutan, dan arah goresan untuk latihan menulis."

- [ ] **Step 4: Run full suite**

Run: `cd app && flutter test && flutter analyze`
Expected: semua lulus, `No issues found!`

- [ ] **Step 5: Commit**

`git commit -m "feat(app): latihan menulis dari pengenalan kanji dan detail kanji, atribusi KanjiVG"`

### Task 6: Gate antislop dan APK

**Files:**
- Create: `anti-slop/gate-app-tahap3-bagian3.md` (LF, format sama dengan `gate-app-tahap3-bagian1.md`)

- [ ] **Step 1:** Jalankan Delivery Gate antislop (mode DURING) untuk layar latihan dan dua tombol baru. Catat temuan beserta statusnya.
- [ ] **Step 2:** `cd app && flutter build apk --release`. Expected: berhasil. Catat ukuran APK di laporan gate.
- [ ] **Step 3:** Commit `docs: gate antislop tahap 3 bagian 3`.
