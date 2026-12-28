# Latihan Lengkapi Kalimat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tab baru 練 Latihan dengan quiz "lengkapi kalimat" 10 soal dari kata yang sudah dipelajari, plus dua perbaikan navbar.

**Architecture:** `ContentRepository` memberi bahan (kata berkartu baca + kalimat bentuk persis, dan daftar tulisan kata berkartu baca). Fungsi murni `buildQuizQuestion` menyusun opsi; `QuizService` merangkai 10 soal. UI GetX: layar tab statis, layar quiz dengan `ControllerScope<QuizController>`.

**Tech Stack:** Flutter 3.50, drift (SQL mentah ke skema `content`), GetX.

**Spec:** `docs/superpowers/specs/2026-12-28-latihan-lengkapi-kalimat-design.md`

## Global Constraints

- Tidak ada yang disimpan ke `user.db`; tidak memanggil `recordReview`/`recordExam`.
- Navigasi lewat `context.push` (`core/utils/navigation.dart`); layar ≤ ~100 baris, widget kecil di `widgets/`.
- Teks UI Bahasa Indonesia; tanpa emoji, tanpa dekorasi baru; pakai `ChoiceOption`, `OptionMark`, `BottomActions`, `SessionHeader`, `ExampleSentences`, `EmptyView`, `LoadingView`, `ErrorView` yang ada.
- Pertahankan line ending tiap file (CRLF untuk file yang sudah CRLF).
- Commit tanpa trailer atribusi Claude; tidak push.

## Review Focus

- Kata yang tulisannya muncul dua kali di kalimat: `＿＿` hanya mengganti span kata, opsi lain tidak boleh tulisan yang ada di kalimat → test di Task 1 (`pengecoh tidak muncul di kalimat`).
- Kata kana saja (mis. する): tetap boleh jadi soal; huruf terakhir sama tetap bekerja → tercakup test Task 1.
- Belum ada kata berkartu baca → layar quiz menampilkan pesan kosong, bukan galat → test Task 3.
- Back di layar quiz kembali ke tab Latihan tanpa dialog → test Task 3.
- Back di tab Kamus/Latihan/Progres pindah ke Belajar → test Task 4.

---

### Task 1: Bahan dan penyusun soal

**Files:**
- Create: `app/lib/domain/entities/quiz.dart` (export di `entities.dart`)
- Create: `app/lib/domain/services/quiz_service.dart`
- Modify: `app/lib/domain/repositories/content_repository.dart`, `app/lib/data/repositories/drift_content_repository.dart` (CRLF), `app/lib/app/dependencies.dart`
- Test: `app/test/domain/quiz_test.dart`, `app/test/data/content_repo_test.dart` (CRLF)

**Interfaces:**
- Produces:
  - `class QuizItem { final String vocabId, written, reading; final ExampleSentence sentence; }`
  - `class QuizQuestion { final QuizItem item; final List<String> options; final int correct; }`
  - `ContentRepository.quizItems(int n) → Future<List<QuizItem>>`: sampai `n` kata acak (tanpa ganda) yang punya kartu `baca:`; kalimatnya kalimat contoh pertama (urut rank) dengan `sentence.word == written`. Kata tanpa kalimat seperti itu dilewati.
  - `ContentRepository.learnedWritten() → Future<List<String>>`: tulisan unik semua kata berkartu `baca:`.
  - `QuizQuestion? buildQuizQuestion(QuizItem item, List<String> pool, Random random)`: kandidat = pool tanpa `written` dan tanpa tulisan yang muncul di `sentence.ja`, unik; acak, lalu urutkan stabil yang huruf terakhirnya sama dengan `written` di depan; ambil 3; null kalau < 3; opsi = jawaban + 3, diacak.
  - `QuizService(ContentRepository content, {Random? random})`, `const quizSize = 10`, `Future<List<QuizQuestion>> build()`: `quizItems(quizSize * 2)`, susun, buang null, ambil 10. Didaftarkan `permanent` di `registerDependencies`.

- [ ] **Step 1: Test domain** — `quiz_test.dart`: `4 opsi berisi jawaban di indeks correct`, `pengecoh berakhiran sama didahulukan` (pool 休む ほか: 読む, 住む, 飲む, 学校, 先生 → semua pengecoh berakhir む), `pengecoh tidak muncul di kalimat` (kalimat memuat 学校 → 学校 bukan opsi), `null kalau pool kurang dari 3`.
- [ ] **Step 2: Test data** — `content_repo_test.dart`: setelah `seedN5`, `quizItems(50)` tidak kosong, semua `vocabId` ada di kata yang di-seed, `sentence.word == written`, tanpa ganda; `learnedWritten()` berisi tulisan 学校. Tanpa seed: keduanya kosong.
- [ ] **Step 3: Jalankan, pastikan gagal** — `flutter test test/domain/quiz_test.dart test/data/content_repo_test.dart` → error kompilasi (belum ada).
- [ ] **Step 4: Implementasi** sesuai Interfaces. SQL `quizItems`: kata `v` dengan `'baca:' || v.id IN (SELECT card_id FROM card_states)`, join `vocab_sentence`/`sentence`, `ORDER BY random()` per kata; saring `word == written` di Dart (start/len UTF-16).
- [ ] **Step 5: Jalankan, pastikan lulus**, lalu commit `feat(app): bahan soal latihan lengkapi kalimat`.

### Task 2: Navbar — ikon terpilih terlihat, tab Latihan

**Files:**
- Modify: `app/lib/core/theme/app_theme.dart`, `app/lib/presentation/shell/shell.dart`
- Create: `app/lib/presentation/practice/practice_screen.dart`
- Test: `app/test/ui/theme_test.dart`, `app/test/ui/home_screen_test.dart`

- [ ] **Step 1: Test** — `theme_test.dart`: `navigationBarTheme.iconTheme` untuk `{WidgetState.selected}` berwarna `ink`, bukan `background`, di terang dan gelap; tanpa selected = `muted`. `home_screen_test.dart`: tab `練`/`Latihan` ada; ketuk → teks `Lengkapi kalimat` dan tombol `Mulai` tampil.
- [ ] **Step 2: Jalankan, gagal.**
- [ ] **Step 3: Implementasi** — `iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: selected ? c.ink : c.muted))`. Shell: destinasi ke-3 `練 Latihan`, `PracticeScreen` di IndexedStack (urutan Belajar, Kamus, Latihan, Progres). `PracticeScreen`: judul `Latihan`, sub-judul `Lengkapi kalimat`, teks `Pilih kata yang hilang dari kalimat. Sampai 10 soal dari kata yang sudah kamu pelajari. Jadwal ulangan tidak berubah.`, `FilledButton('Mulai')` → `context.push(const QuizScreen())` (Task 3; di task ini tombol boleh dibuat setelah Task 3 ada — kerjakan Task 2 setelah Task 3 kalau perlu).
- [ ] **Step 4: Lulus, commit** `fix(app): kanji tab terpilih terlihat; feat(app): tab Latihan`.

### Task 3: Layar quiz

**Files:**
- Create: `app/lib/presentation/quiz/quiz_controller.dart`, `quiz_screen.dart`, `widgets/quiz_question_view.dart`, `widgets/quiz_result_view.dart`
- Test: `app/test/ui/quiz_screen_test.dart`

**Interfaces:**
- Consumes: `QuizService.build()`, `QuizQuestion`.
- Produces: `QuizScreen()`; `QuizController` dengan `state: Rx<AsyncState<List<QuizQuestion>>>`, `index: RxInt`, `chosen: RxnInt` (jawaban soal ini), `correctCount`, `wrong: List<({QuizQuestion q, int chosen})>`, `finished: RxBool`, `pick(int)`, `next()`, `restart()`.

- [ ] **Step 1: Test** (pola `exam_screen_test.dart`, baca soal dari `QuizQuestionView`):
  - `soal menampilkan kalimat dengan ＿＿ dan terjemahan` → `find.textContaining('＿＿')`, terjemahan tampil, header `Latihan` 1 dari N.
  - `jawab benar → ditandai, kalimat utuh tampil, Lanjut` → `Jawaban benar` tampil, `ExampleSentences` ada, tombol `Lanjut`.
  - `semua benar → N / N benar, Main lagi mengulang dari soal 1`.
  - `jawab salah → muncul di daftar Jawaban salah dengan pilihanmu`.
  - `tanpa kata dipelajari → Belum cukup kata yang dipelajari untuk latihan.`
  - `back di layar quiz kembali tanpa dialog` (dibuka dari layar "buka" `pumpScreen`).
- [ ] **Step 2: Jalankan, gagal.**
- [ ] **Step 3: Implementasi.** Soal: `Text.rich` before + `＿＿` + after (kanjiStyle 22), terjemahan `mutedStyle`, opsi `ChoiceOption` (fontSize 22, romaji `''`), `onTap` null setelah dijawab; mark: correct → `correct`, pilihan salah → `chosenWrong`, lain → `other`. Setelah dijawab: `ExampleSentences([s], showTitle: false)` + `BottomActions(FilledButton('Lanjut' / soal terakhir 'Lihat hasil'))`. Hasil: `'$benar / $total benar'`, `Jawaban salah` dengan tulisan, bacaan, `pilihanmu <coret>`; `BottomActions` `Main lagi` (OutlinedButton, `restart()` = build ulang) dan `Selesai` (pop). Kosong: `EmptyView` pesan spec; gagal: `ErrorView('Latihan gagal dimuat.')`.
- [ ] **Step 4: Lulus, commit** `feat(app): layar latihan lengkapi kalimat`.

### Task 4: Back di tab

**Files:** Modify `app/lib/presentation/shell/shell.dart`; Test `app/test/ui/home_screen_test.dart`

- [ ] **Step 1: Test** `back di tab Kamus pindah ke Belajar, di Belajar tidak ditahan`: ketuk Kamus, `handlePopRoute()` → `true` dan selectedIndex 0; lagi → `false`.
- [ ] **Step 2: Gagal. Step 3:** `PopScope(canPop: index == 0, onPopInvokedWithResult: (didPop, _) { if (!didPop) controller.select(0); })`.
- [ ] **Step 4: Lulus; seluruh suite + `flutter analyze` bersih; commit** `fix(app): back di tab kembali ke Belajar`.
