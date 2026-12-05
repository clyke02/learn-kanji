# Gate antislop: aplikasi tahap 2

Tanggal: 2026-12-05. Mode: DURING. Arah: spec 10.1 (kertas dan tinta, aksen merah cap, kotak 原稿用紙), dial ENERGY 1 / RHYTHM 1 / MOTION 1.

Layar yang diperiksa (disentuh Task 6–11): sesi kosakata (pengenalan kata, pilihan ganda baca/tulis), detail kosakata, detail kanji (bagian "Contoh kosakata"), kamus (bagian Kanji dan Kosakata), Hari ini, Pengaturan (kartu baru per hari, pengingat), Progres (ringkasan, grafik 14 hari, baris Kosakata).

## Temuan dan perbaikan

| # | Prioritas | Aturan | Temuan | Status |
|---|---|---|---|---|
| 1 | HIGH | R-03 | Kepala detail kanji (kotak 140 + contoh tulisan tangan + "Bentuk tulisan tangan") meluap 221 px di layar 320 dp dengan teks 1,3×. Ditemukan oleh test layout baru. | Diperbaiki: kolom kanan dibungkus `Flexible`, keterangan turun baris. Test `layout_test` merah lalu hijau. |
| 2 | MEDIUM | 10.4 (target 48 dp) | Kolom grafik 14 hari hanya sekitar 22 dp lebar, jadi memilih hari lewat ketukan butuh presisi. | Diperbaiki: grafik bisa digeser (scrub) dengan jari, selain diketuk. Test `progress_test` merah lalu hijau. |
| 3 | LOW | R-39 | `VocabTile` (dan `KanjiResultTile` dari tahap 1) memakai `InkWell` tanpa peran tombol eksplisit. Label terbaca dari teksnya. | Diperbaiki setelah gate: keduanya dibungkus `Semantics(button: true)`. Test `dictionary_test` merah lalu hijau. |
| 4 | LOW | R-32 | Grafik tidak bisa dipilih per hari dengan keyboard/pembaca layar. Pembaca layar mendapat ringkasan total dan rata-rata. | Diperbaiki setelah gate: panah kiri/kanan memindah hari, garis tepi tinta di kolom terpilih saat fokus, dan pembaca layar bisa menggeser hari seperti slider. Test `progress_test` merah lalu hijau. |

## Blok 1: Hard Gate

- R-02 PASS: `grep "—" lib` kosong.
- R-03 PASS: `layout_test` (320 × 568, teks 1,3×, terang dan gelap) membuka detail kosakata kata 9 karakter, detail kanji sampai "Contoh kosakata", hasil kamus 休, Progres dengan grafik, dan Pengaturan dengan pengingat 19.00, digulir sampai bawah. Tanpa overflow setelah temuan 1 diperbaiki.
- R-17, R-18, R-36, R-38 PASS: angka di layar hanya dari data pengguna (log, kartu) dan `content.db`; tidak ada testimoni atau klaim.
- R-23 PASS: tidak ada aset baru. Notifikasi memakai ikon peluncur yang sudah ada.
- R-24 PASS: tidak ada tautan navigasi baru; tab tetap empat.
- R-25 PASS: kontras token dihitung: tinta 14,97 / 14,27, muted 6,42 / 7,70 di latar (terang / gelap), muted di `line` 5,30 / 5,44. Batang grafik memakai tinta di atas latar.
- R-26 PASS: setiap kontrol baru punya perilaku dan dites: "Edit arti dan bacaan" (simpan, Kembalikan asli), baris kanji di detail kata, contoh kosakata, baris kosakata di kamus, stepper kartu baru, baris "Pengingat harian", "Matikan", grafik (ketuk dan geser).
- R-27 PASS: detail kosakata punya memuat, galat ("Detail kata gagal dimuat." + Coba lagi), dan tidak ditemukan ("Kata ini tidak ada di data aplikasi."). Kamus: petunjuk, memuat, galat, tidak ditemukan; bagian kosong disembunyikan. Progres: akurasi "belum ada data", streak 0, grafik kosong tetap menampilkan garis dasar, level kosong menampilkan "Belum ada kanji yang dipelajari.". Contoh kosakata disembunyikan kalau tidak ada.
- R-32 PASS dengan catatan (temuan 4): semua kontrol memakai widget Material bawaan yang bisa difokus.
- R-33 PASS: semua fitur ditulis di source.
- R-34 PASS: tema terang dan gelap dites di `layout_test`; tidak ada warna hardcode di luar `core/theme` (`grep "Color(0x" lib` hanya di `colors.dart`).
- R-35 PASS dengan catatan: `flutter test` 136/136, `flutter build apk --release` sukses (61,6 MB). Belum dijalankan di HP (tidak ada perangkat tersambung), termasuk notifikasi pengingat.
- R-37 PASS: Design Read dan dial ada di spec 10.1.
- R-39 PASS dengan catatan (temuan 3): tombol ikon punya tooltip ("Kurangi", "Tambah"); kolom isian dialog berlabel ("Arti", "Bacaan"); baris kanji di detail kata punya label semantik "Kanji 休 …"; grafik punya label ringkasan. Tidak ada animasi baru.
- R-28, R-40: tidak berlaku (tanpa FAQ, bukan halaman web).

## Blok 2: Purpose-Gate

- R-01, R-07, R-10, R-12, R-13 PASS: tanpa gradien, grid latar, kaca, bayangan besar, atau glow.
- R-04 PASS: ikon baru hanya centang/silang di penanda jawaban (makna benar/pilihanmu, disertai teks) dan +/− di stepper.
- R-06 PASS: huruf mengikuti spec 10.3 (Literata, Noto Serif JP, Klee One).
- R-08, R-09, R-14, R-19, R-22 PASS: tanpa panah dekoratif, badge kapsul, kartu fitur seragam, animasi templat, atau ilustrasi. Label level "N5" dan "di luar jalur belajar" adalah teks biasa, bukan kapsul.

## Blok 3: Liveliness

- Dial dideklarasikan (spec 10.1) dan diikuti: tanpa gerak baru, ritme tenang.
- Titik fokus per layar: detail kosakata = kata di kotak 原稿用紙; kamus = kolom cari; Progres = grafik 14 hari; sesi = kata di kotak.
- Spasi struktural: jarak antar-bagian 20–32 dp, rapat di dalam bagian.
- Satu aksen: merah cap tetap hanya di Lupa, tab aktif, dan garis kotak (`grep ".shu" lib/presentation` hanya di `grade_bar.dart`). Jawaban salah ditandai teks dan ikon.
- Motif identitas: kotak 原稿用紙 dipakai untuk kata di sesi dan detail kosakata.

## Blok 4: Craftsmanship

- C-1..C-5 PASS: setiap keputusan visual punya alasan di ledger (penanda jawaban di bawah teks, contoh kosakata di bawah aksi, grafik satu seri tanpa legenda).
- R-05 PASS: tidak ada templat; ringkasan Progres berupa tiga baris teks, bukan kartu statistik.
- R-11, R-15, R-16, R-20, R-21, R-29, R-30, R-31 PASS: radius kecil seperti tahap 1, tombol dengan kata kerja spesifik ("Edit arti dan bacaan", "Tambah 5 kartu", "Matikan"), tanpa buzzword, tema ikut sistem, palet tetap 7 token spec.

## Hasil

PASS setelah temuan 1 dan 2 diperbaiki. Temuan 3 dan 4 (LOW) juga sudah diperbaiki setelah gate.
