# Ujian per Level Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ujian gaya JLPT per level (10 soal 漢字読み + 10 soal 表記). Kalau gagal, kartu yang salah dijadwalkan ulang, dan kartu baru level berikutnya dikunci sampai ujian ulang lulus.

**Architecture:**
- Aturan ujian berupa fungsi murni di domain (`exam_rules.dart`, `exam_question.dart`).
- `ExamService` menyusun soal dari repository dan menyimpan hasil lewat satu transaksi di `user.db` (tabel baru `exam_attempts`, skema 3).
- Kunci kartu baru berupa parameter `lockedBelow` di `nextNewCards`, yang dihitung `SessionEngine` dari percobaan terakhir.
- UI terdiri dari layar ujian baru, blok di beranda, dan baris di progres.

**Tech Stack:** Flutter 3.50, drift 2.35 (raw SQL ke skema `content`), GetX (`ControllerScope`, `AsyncLoader`, `Obx`), fsrs; pipeline Python 3.11 (font).

**Spec:** `docs/superpowers/specs/2026-12-18-tahap3-ujian-design.md`

## Global Constraints

- Lulus: `correct * 10 >= total * 7` (14 dari 20). Susunan: 10 漢字読み lalu 10 表記; kata soal minimal 20.
- Perintah soal (spec 3.3), label di baris sendiri:
  - N5/N4: `もんだい1` / `＿＿の ことばは ひらがなで どう かきますか。`, `もんだい2` / `＿＿の ことばは どう かきますか。`
  - N3–N1: `問題1` / `＿＿の言葉の読み方として最もよいものを一つ選びなさい。`, `問題2` / `＿＿の言葉を漢字で書くとき、最もよいものを一つ選びなさい。`
- Teks UI persis seperti spec 3.4, 4.4, 5.1, dan 5.2. Hasil memakai `合格` / `不合格`.
- Selama ujian tidak ada romaji, terjemahan, atau arti.
- Kode: clean architecture + GetX. Layar dan widget sekitar 100 baris atau kurang. Navigasi lewat `context.push`/`context.pop`. Teks dan komentar dalam bahasa Indonesia.
- Pertahankan line ending tiap file (cek `git ls-files --eol`). Tanpa trailer `Co-Authored-By`. Tidak push, tidak merge.

## Review Focus

1. Bacaan hasil edit sama dengan salah satu pengecoh, sehingga soal hanya punya 3 opsi. Kata itu diganti kata lain, dan ujian tetap 20 soal kalau kata cukup. Test: Task 4.
2. Kartu dari percobaan gagal sudah tidak ada (kata hilang dari konten atau kartunya terhapus). Kartu itu tidak ditunggu, jadi ujian tidak terkunci selamanya. Test: Task 2.
3. Ujian ditutup di tengah: tidak ada percobaan atau review yang tersimpan. Test: Task 5.
4. Satu kanji salah di dua soal 表記 (atau kartu `baca:` yang sama dari dua jalur): dijadwalkan ulang sekali. Test: Task 1.
5. Kalimat terpanjang dengan 4 opsi di layar 320 × 568, teks 1,3×, terang dan gelap: tanpa overflow. Test: Task 6.

---

### Task 1: Aturan ujian dan font ＿

**Files:**
- Create: `app/lib/domain/entities/exam.dart` (export dari `entities.dart`), `app/lib/domain/services/exam_rules.dart`, `app/test/domain/exam_rules_test.dart`
- Modify: `pipeline/kanjiapp_pipeline/fonts.py` (CRLF), `pipeline/tests/test_fonts.py`

**Interfaces:**
- Produces (entity, `exam.dart`):
  ```dart
  class ExamAttempt { const ExamAttempt({required level, required takenAt, required correct, required total, required lapsedCards});
    final int level; final DateTime takenAt; final int correct, total; final List<String> lapsedCards;
    bool get passed => examPassed(correct, total); }
  /// Satu soal. kind: baca = 漢字読み, tulis = 表記. Kalimat dipecah [before][target][after]; target digarisbawahi.
  class ExamQuestion { const ExamQuestion({required kind, required vocabId, required written, required reading,
    required before, required target, required after, required options, required correct});
    final CardKind kind; final String vocabId, written, reading, before, target, after; final List<String> options; final int correct; }
  ```
- Produces (`exam_rules.dart`):
  - `const examPartSize = 10; const examMinWords = 20;`
  - `bool examPassed(int correct, int total)`
  - `class ExamStatus { level, unlocked, last (ExamAttempt?), remaining (int); bool get failed; bool get canStart => unlocked && remaining == 0; }`
  - `ExamStatus examStatus({required int level, required LevelProgress kanji, required int words, ExamAttempt? last, int remaining = 0})`
  - `int examLockLevel(Iterable<ExamAttempt> latest)`
  - `ExamStatus? homeExam(List<ExamStatus> all)`
  - `List<String> lapsedCards(List<({ExamQuestion q, int chosen})> wrong, bool Function(String cardId) hasCard)`

- [ ] **Step 1: Tulis test `exam_rules_test.dart`**
  - `examPassed(14, 20)` true, `examPassed(13, 20)` false.
  - `examStatus`: kanji 78/79 → `unlocked` false; 79/79 dengan words 19 → false; 79/79 dengan words 20 → true. Percobaan gagal dengan `remaining: 3` → `failed` true dan `canStart` false; `remaining: 0` → `canStart` true. Percobaan lulus → `failed` false.
  - `examLockLevel`: kosong → 0; [N5 lulus] → 0; [N5 gagal, N4 gagal] → 5; [N5 lulus, N4 gagal] → 4.
  - `homeExam`, urutan prioritas spec 5.1:
    - gagal-menunggu menang atas terbuka;
    - dua level gagal → level dengan angka terbesar;
    - tanpa gagal → level termudah yang `unlocked` dan belum pernah lulus;
    - semua lulus atau tidak ada yang terbuka → null.
  - `lapsedCards`:
    - baca salah → `['baca:休む|やすむ']`;
    - tulis salah tanpa kartu tulis → `baca:`;
    - tulis salah dengan kartu tulis → `tulis:`;
    - tulis `休日` dipilih `体日` dan `kanji:休` ada → menambah `kanji:休`, tidak menambah `kanji:日`;
    - panjang opsi berbeda → tanpa kanji;
    - dua soal tulis yang sama-sama salah di 休 → `kanji:休` sekali;
    - kanji tanpa kartu tidak ditambahkan.
- [ ] **Step 2:** `cd app && flutter test test/domain/exam_rules_test.dart`. Expected: FAIL (file belum ada).
- [ ] **Step 3: Implementasi `exam.dart` dan `exam_rules.dart`**
  - Perbandingan posisi di `lapsedCards` memakai `runes`.
  - Kanji dikenali dengan `hasKanji` dari `search_query.dart`.
  - Urutan hasil mengikuti urutan soal, tanpa duplikat.
- [ ] **Step 4:** test yang sama. Expected: PASS.
- [ ] **Step 5: Font ＿**
  - Test `test_charset_includes_exam_underline` di `test_fonts.py`: `"＿" in charset(db)`. Jalankan; Expected: FAIL.
  - Tambahkan `＿` ke `EXTRA_CHARS`. Expected: PASS.
  - Jalankan `cd pipeline && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline fonts && .venv/Scripts/python -X utf8 -m kanjiapp_pipeline app`.
- [ ] **Step 6:** Commit `feat: aturan ujian per level dan karakter ＿ di subset font`.

### Task 2: Data pengguna: tabel `exam_attempts`

**Files:**
- Modify:
  - `app/lib/data/db/database.dart`: tabel `ExamAttempts` (`id` autoinc, `level` int, `takenAt` datetime, `correct` int, `total` int, `passed` bool, `lapsedCards` text); `currentSchemaVersion = 3`; `if (from < 3) await m.createTable(examAttempts);`
  - `database.g.dart`: lewat `dart run build_runner build --delete-conflicting-outputs`.
  - `app/lib/domain/repositories/user_repository.dart`
  - `app/lib/data/repositories/drift_user_repository.dart` (CRLF)
- Test: `app/test/data/user_repo_test.dart`, `app/test/data/migration_test.dart`

**Interfaces:**
- Produces (`UserRepository`):
  - `Future<Map<int, ExamAttempt>> latestExams()`: percobaan terakhir per level (`taken_at` terbesar, lalu `id`).
  - `Future<int> unreviewedSince(List<String> cardIds, DateTime at)`: kartu di [cardIds] yang masih ada di `card_states` dan belum punya log review dengan `reviewed_at > at`.
  - `Future<void> recordExam(ExamAttempt a, List<({CardState card, int durationMs})> lapses)`: satu transaksi. Simpan percobaan (`lapsed_cards` dipisah `\n`), lalu `recordReview(card, Grade.lupa, at: a.takenAt, durationMs, isFirst: false)` untuk setiap lapse.

- [ ] **Step 1: Test**
  - `user_repo_test`:
    - `recordExam` menyimpan percobaan, dan `latestExams()[5]` mengembalikan percobaan terbaru dengan `lapsedCards` utuh.
    - Kartu lapse punya log rating Lupa pada `takenAt`.
    - `unreviewedSince(['baca:a', 'baca:hilang'], t)` = 1 sebelum `baca:a` dinilai lagi (`baca:hilang` tidak punya kartu), lalu 0 setelah `recordReview` pada t + 1 menit.
    - Rollback: `openTestDb(interceptor: ...)` dengan interceptor yang melempar galat pada statement pertama berisi `review_logs` → `recordExam` melempar, dan `latestExams()` tetap `{}`.
  - `migration_test`: DB skema 1 dibuka, lalu `exam_attempts` ada dan kosong (`latestExams()` → `{}`).
- [ ] **Step 2:** `flutter test test/data/user_repo_test.dart test/data/migration_test.dart`. Expected: FAIL (compile).
- [ ] **Step 3:** Implementasi tabel, migrasi, codegen, dan tiga method.
- [ ] **Step 4:** test yang sama, lalu `flutter test test/data/backup_test.dart`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(app): tabel percobaan ujian di user.db (skema 3)`.

### Task 3: Kata soal dan kunci kartu baru

**Files:**
- Modify:
  - `app/lib/domain/repositories/content_repository.dart`
  - `app/lib/data/repositories/drift_content_repository.dart` (CRLF)
  - `app/lib/domain/services/session_engine.dart` (CRLF)
- Test: `app/test/data/new_cards_test.dart`, `app/test/data/content_repo_test.dart`, `app/test/domain/session_test.dart`

**Interfaces:**
- Consumes: `UserRepository.latestExams()`, `examLockLevel` (Task 1, 2).
- Produces (`ContentRepository`):
  - `Future<List<String>> examWords(int level)`: ID kata `in_path = 1`, `level = ?`, punya kartu `baca:`, `hasKanji(written)`; urut `learn_order`.
  - `nextNewCards(int n, {required List<String> priority, required List<String> pending, int lockedBelow = 0})`
  - `Future<int> vocabQueue({int lockedBelow = 0})`
- Aturan kunci (spec 4.3), saat `lockedBelow = L`:
  - kanji jalur ditambah `AND level >= L`; antrean prioritas tidak berubah;
  - kata `baca:` memakai `v.level >= max(activeLevel, L)`;
  - kartu `tulis:` ditambah `AND v.level >= L`.
  - `L = 0` tidak mengubah apa pun.

- [ ] **Step 1: Test**
  - `new_cards_test`:
    - semua kanji N5 dikenal dan `lockedBelow: 5` → `next(10)` tidak memuat `kanji:` level 4 dan tidak memuat kata level < 5;
    - dengan `priority: ['凪']` → `kanji:凪` tetap keluar;
    - `vocabQueue(lockedBelow: 5)` < `vocabQueue()`;
    - `lockedBelow: 0` sama dengan tanpa parameter.
  - `content_repo_test`:
    - setelah 日, 本, dan `baca:日本|にほん` di-seed, `examWords(5)` memuat `日本|にほん`;
    - kata tanpa kartu baca tidak masuk;
    - kata kana saja tidak masuk;
    - `examWords(1)` kosong.
  - `session_test`: percobaan N5 gagal tersimpan dan semua kanji N5 dikenal → langkah-langkah `start()` tidak pernah `LessonStep` kanji level 4.
- [ ] **Step 2:** jalankan ketiga file. Expected: FAIL.
- [ ] **Step 3:** Implementasi.
  - `SessionEngine.start` menyimpan `_lock = examLockLevel((await user.latestExams()).values)` dan meneruskannya ke `nextNewCards`.
  - `vocabQueue` di dalam `nextNewCards` memakai lock yang sama.
- [ ] **Step 4:** ketiga file. Expected: PASS.
- [ ] **Step 5:** Commit `feat(app): kunci kartu baru level berikutnya setelah ujian gagal`.

### Task 4: Menyusun soal dan menyimpan hasil (`ExamService`)

**Files:**
- Create: `app/lib/domain/services/exam_question.dart`, `app/lib/domain/services/exam_service.dart`, `app/test/domain/exam_service_test.dart`
- Modify: `app/lib/app/dependencies.dart` (daftarkan `ExamService`, permanen, sebelum controller)

**Interfaces:**
- Consumes: Task 1, 2, 3; `buildQuestion` (`choice_question.dart`); `ExampleSentence.word/before/after`.
- Produces:
  - `ExamQuestion buildExamQuestion(VocabDetail d, CardKind kind, Random r)`:
    - opsi dan `correct` dari `buildQuestion` (romaji diabaikan);
    - konteks sesuai spec 3.2: kalimat pertama dengan `s.word == written`, dan untuk tulis `written` hanya muncul sekali di `s.ja`;
    - untuk tulis, `target = reading`;
    - tanpa kalimat: `before`/`after` kosong, dan `target` berisi written (baca) atau reading (tulis).
  - `class ExamService { ExamService({required UserRepository user, required ContentRepository content, required Srs srs, required DateTime Function() clock, Random? random}); ... }`:
    - `Future<List<ExamStatus>> statuses()`: level dari `content.levelProgress()` (5 → 1); `words = examWords(level).length`; `last` dari `latestExams()`; `remaining = unreviewedSince(last.lapsedCards, last.takenAt)` kalau gagal, kalau tidak 0.
    - `Future<List<ExamQuestion>> build(int level)`: acak `examWords(level)`, lalu ambil kata yang soalnya punya 4 opsi. 10 pertama soal baca, lalu 10 soal tulis. Berhenti di 20.
    - `Future<ExamAttempt> submit(int level, List<ExamQuestion> qs, List<int> chosen, List<int> durationsMs)`:
      - hitung benar dan `lapsedCards` (`hasCard` lewat `user.card`);
      - untuk setiap lapse: `srs.review(card, Grade.lupa, now, durationMs: durasi soal pertama yang menghasilkannya)`;
      - `user.recordExam`, lalu kembalikan percobaan.

- [ ] **Step 1: `exam_service_test.dart`** (DB test, `content.db` asli, `Random(1)`, jam tetap)
  - Seed semua kanji N5 dan `baca:` untuk 30 kata N5 berkanji pertama. `statuses()` → N5 `unlocked`; N4 tidak `unlocked`; N1 tidak `unlocked`.
  - `build(5)`:
    - 20 soal, 10 baca lalu 10 tulis, `vocabId` unik;
    - setiap soal punya 4 opsi unik, dan `options[correct]` = reading (baca) atau written (tulis);
    - `before + target + after` sama dengan kalimat (kalau ada) atau `target` saja.
  - `buildExamQuestion` untuk `休む|やすむ` (bentuk di kalimat 休み, bukan 休む) → `before`/`after` kosong. Untuk `学校|がっこう` tulis, kalau ada kalimat yang memenuhi syarat → `target == 'がっこう'` dan `before + after` tidak memuat 学校.
  - Review Focus 1: override bacaan sebuah kata menjadi salah satu pengecoh baca → kata itu tidak muncul sebagai soal baca, dan `build(5)` tetap 20.
  - `submit`:
    - semua benar → lulus, `lapsedCards` kosong, tanpa log baru;
    - 7 salah → gagal, kartu-kartunya `state` relearning/learning dan punya log Lupa;
    - `statuses()` N5 `remaining` = jumlah kartu lapse;
    - setelah semuanya dinilai di menit berikutnya → `canStart`.
- [ ] **Step 2:** `flutter test test/domain/exam_service_test.dart`. Expected: FAIL.
- [ ] **Step 3:** Implementasi.
- [ ] **Step 4:** test yang sama dan `flutter analyze`. Expected: PASS, bersih.
- [ ] **Step 5:** Commit `feat(app): penyusun soal ujian dan penyimpanan hasil`.

### Task 5: Layar ujian

**Files:**
- Create in `app/lib/presentation/exam/`:
  - `exam_controller.dart`
  - `exam_screen.dart`
  - `widgets/exam_question_view.dart`
  - `widgets/exam_result_view.dart`
- Modify: `app/lib/presentation/session/widgets/session_header.dart` (parameter `closeTooltip`, default `'Akhiri sesi'`)
- Test: `app/test/ui/exam_screen_test.dart`

**Interfaces:**
- Consumes: `ExamService` (Get.find), `DataChanges.notify()` setelah submit.
- Produces: `ExamScreen(int level)`.
- Controller (`ExamController(int level)`, `AsyncLoader`):
  - `state: Rx<AsyncState<List<ExamQuestion>>>`, `index`, `result: Rxn<ExamAttempt>`;
  - `wrong`: daftar `(q, chosen)` untuk layar hasil;
  - `pick(int option)`: catat jawaban dan durasi (dari `Clock`); di soal terakhir panggil `submit`.
- Soal:
  - label (`もんだい1`/`問題1` dan seterusnya, `mutedStyle`), lalu perintah (`bodyStyle`);
  - kalimat `Text.rich` dengan target `TextDecoration.underline`, gaya `kanjiStyle(22)`;
  - 4 `ChoiceOption` (`romaji: ''`, `mark: OptionMark.none`).
- Header: `SessionHeader(title: 'Ujian N5', done: index, total: 20, closeTooltip: 'Keluar dari ujian')`.
- `PopScope` dan `showConfirmDialog(title: 'Keluar dari ujian?', message: 'Jawabanmu tidak disimpan.', cancelLabel: 'Lanjutkan', confirmLabel: 'Keluar')`.
- Hasil:
  - `合格`/`不合格` (`kanjiStyle(40)`);
  - `'$correct / $total benar ($persen%)'`;
  - kalau gagal dan level > 1: `'Kartu baru N${level - 1} dikunci sampai ujian N$level lulus. Ulangi kartu yang salah di sesi, lalu ujian bisa diulang.'`;
  - `'Jawaban salah'` dan per soal: written, reading, pilihan (dicoret, `mutedStyle`), jawaban benar;
  - `FilledButton('Selesai')` → `context.pop`.

- [ ] **Step 1: `exam_screen_test.dart`** (seed seperti Task 4)
  - Soal pertama menampilkan `もんだい1` dan perintah N5 baca; soal ke-11 menampilkan `もんだい2`.
  - Menjawab 20 soal benar → `合格`, `20 / 20 benar (100%)`, dan percobaan tersimpan. Jawaban benar dibaca dari `tester.widget<ExamQuestionView>(...).question`, lalu diketuk lewat `find.widgetWithText(ChoiceOption, q.options[q.correct])`.
  - Menjawab semua salah → `不合格`, teks kunci N4, `Jawaban salah` terlihat.
  - Review Focus 3: tutup di soal 3 → dialog → `Keluar` → `latestExams()` kosong dan log review tidak bertambah.
- [ ] **Step 2:** jalankan. Expected: FAIL.
- [ ] **Step 3:** Implementasi.
- [ ] **Step 4:** jalankan, lalu `flutter analyze`. Expected: PASS.
- [ ] **Step 5:** Commit `feat(app): layar ujian per level`.

### Task 6: Beranda, progres, dan layout

**Files:**
- Create: `app/lib/presentation/home/widgets/exam_block.dart`, `app/lib/presentation/progress/widgets/exam_line.dart`
- Modify:
  - `home_controller.dart`: `TodayData.exam` (`ExamStatus?`) dari `homeExam(await ExamService.statuses())`
  - `home_screen.dart`: blok setelah `LevelStatus`, jarak 32
  - `progress_controller.dart`: `exams: Map<int, ExamStatus>`
  - `progress_screen.dart`
  - `level_progress_row.dart`: parameter opsional `exam`, ditampilkan setelah baris Kosakata
- Test: `app/test/ui/home_screen_test.dart`, `app/test/ui/progress_test.dart` (atau file progres yang ada), `app/test/ui/layout_test.dart` (CRLF)

**Interfaces:**
- Teks blok beranda persis spec 5.1:
  - `'Ujian N$l belum lulus (${c} / ${t}). Kartu baru N${l-1} dikunci. Ulangi $r kartu lagi di sesi, lalu ujian bisa diulang.'`
  - `'Ujian N$l belum lulus. Kartu yang salah sudah diulang.'` + `OutlinedButton('Ulangi ujian N$l')`
  - `'Semua kanji N$l sudah diperkenalkan. 20 soal bacaan dan tulisan, lulus 70%.'` + `OutlinedButton('Mulai ujian N$l')`
- Baris progres: `'Ujian: lulus $c / $t'` atau `'Ujian: belum lulus $c / $t'`, dan `TextButton` `'Mulai ujian N$l'`/`'Ulangi ujian N$l'` kalau `canStart`.

- [ ] **Step 1: Test**
  - `home_screen_test`:
    - DB kosong → tidak ada teks "Ujian";
    - kanji N5 dan 30 kata di-seed → teks terbuka dan tombol `Mulai ujian N5` membuka `ExamScreen`;
    - percobaan gagal dengan 2 kartu belum dinilai → teks menunggu `Ulangi 2 kartu lagi`, tanpa tombol;
    - setelah keduanya dinilai → `Ulangi ujian N5`.
  - progres: percobaan lulus 17/20 → `Ujian: lulus 17 / 20` dan `Mulai ujian N5`.
  - `layout_test` (Review Focus 5), terang dan gelap, 320 × 568, teks 1,3×:
    - layar ujian dengan soal yang kalimatnya terpanjang (pilih dari `build(5)` lewat seed, atau gulir semua soal);
    - layar hasil gagal dengan 20 jawaban salah, digulir sampai `Selesai`;
    - beranda dengan blok menunggu.
- [ ] **Step 2:** jalankan. Expected: FAIL.
- [ ] **Step 3:** Implementasi.
- [ ] **Step 4:** `flutter test` (seluruh suite) dan `flutter analyze`. Expected: semua PASS, bersih.
- [ ] **Step 5:** Commit `feat(app): ujian di beranda dan progres`.

### Task 7: Gate antislop dan APK

- [ ] **Step 1:** Render visual sementara dengan font asli, terang dan gelap, lalu hapus: soal 漢字読み berkalimat, soal 表記, hasil lulus, hasil gagal, dan beranda dengan blok ujian. Periksa, lalu catat di `anti-slop/gate-app-tahap3-bagian5.md` (LF, format sama dengan bagian 4).
- [ ] **Step 2:** `cd app && flutter build apk --release`, verifikasi `CN=Kanji`, catat ukuran. Jalankan juga pipeline `pytest -q`.
- [ ] **Step 3:** Commit `docs: gate antislop tahap 3 bagian 5`.
