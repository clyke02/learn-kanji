# Gate antislop: aplikasi tahap 3 bagian 5 (ujian per level)

Tanggal: 2026-12-18. Mode: DURING.

Arah tetap dari spec 10.1 tahap 1: kertas dan tinta, aksen merah cap, kotak 原稿用紙. Dial ENERGY 1, RHYTHM 1, MOTION 1. Tidak ada token warna atau aset baru. Huruf: hanya ＿ yang ditambahkan ke subset font.

**Layar yang diperiksa:**
- Layar ujian: soal 漢字読み dan 表記, dengan dan tanpa kalimat.
- Hasil lulus dan hasil gagal.
- Blok ujian di beranda.
- Baris ujian di progres.

**Cara memeriksa visual:** layar dirender ke PNG dengan font asli lewat test golden sementara (sudah dihapus). Kasus yang dirender, terang dan gelap:
- soal 漢字読み berkalimat;
- soal 表記 berkalimat;
- hasil gagal 12/20;
- hasil lulus 19/20;
- beranda dengan ujian N5 terbuka.

## Temuan dan perbaikan

| # | Prioritas | Aturan | Temuan | Status |
|---|---|---|---|---|
| 1 | LOW | R-15 | Daftar jawaban salah menulis "benar おおきい", padahal baris di atasnya sudah memuat tulisan dan bacaan yang benar. Teks yang sama muncul dua kali per soal. | Diperbaiki: tiap soal kini berisi tulisan, bacaan, dan "pilihanmu" yang dicoret. |
| 2 | LOW | C-5 | Penilaian Lupa dari ujian ikut dihitung di statistik akurasi dan jumlah review harian (spec 4.2). | Dicatat. Ini disengaja, karena itu memang jawaban salah. Kalau Rizky ingin statistik hanya dari sesi, log perlu kolom sumber. |
| 3 | LOW | R-35 | APK rilis 133,8 MB (sebelumnya 133,4 MB). | Dicatat. |

## Blok 1: Hard Gate

- **R-02 PASS:** tidak ada em dash di file baru.
- **R-03 PASS:** `layout_test` menjalankan ujian penuh lewat aplikasi di 320 × 568 dengan teks 1,3×, terang dan gelap. Ujian dibuka dari beranda, 20 soal dijawab, layar hasil gagal digulir sampai Selesai, lalu beranda dengan blok menunggu. Tanpa overflow.
- **R-17, R-18, R-36, R-38 PASS:** tidak ada klaim baru. Angka di layar (nilai, jumlah kartu) berasal dari data pengguna.
- **R-23 PASS:** tidak ada aset baru.
- **R-24, R-26 PASS:** semua tombol dites:
  - Mulai ujian dan Ulangi ujian (beranda);
  - Mulai ujian (progres);
  - keempat opsi;
  - Tutup dengan dialog Keluar/Lanjutkan;
  - Selesai.
  Tombol ujian disembunyikan selama kartu yang salah belum diulang.
- **R-25 PASS:** warna yang dipakai sudah ada: `ink`, `muted` (6,42 terang, 7,70 gelap). Garis bawah memakai `ink`.
- **R-27 PASS:** ada keadaan memuat, keadaan galat (termasuk level tanpa kata soal, dengan tombol kembali), dan keadaan menunggu ulangan. Keluar di tengah ujian tidak menyimpan apa pun (dites).
- **R-32, R-39 PASS:** opsi adalah tombol biasa dengan teks, dan tombol tutup punya tooltip "Keluar dari ujian".
- **R-33 PASS:** semua perubahan ditulis di source.
- **R-34 PASS:** terang dan gelap dirender dan dites. Tidak ada `Color(0x` baru.
- **R-35 PASS dengan catatan (temuan 3):**
  - `flutter test` 247/247 dan `flutter analyze` bersih.
  - `flutter build apk --release` sukses, ditandatangani `CN=Kanji`.
  - Pipeline 127/127.
- **R-37 PASS:** arah dan dial tetap.
- **R-28, R-40:** tidak berlaku.

## Blok 2: Purpose-Gate

- **R-01, R-07, R-10, R-12, R-13 PASS:** tanpa gradien, kaca, bayangan, atau glow.
- **R-04, R-09 PASS:** tanpa ikon atau badge baru. Lulus dan gagal ditulis sebagai 合格 dan 不合格, bukan ikon centang atau silang. Merah cap tidak dipakai untuk kegagalan, karena merah cap khusus koreksi goresan dan tombol Lupa.
- **R-14 PASS:** jawaban salah berupa daftar teks, bukan kartu.
- **R-19 PASS:** tanpa animasi baru. Soal berganti langsung.

## Blok 3: Liveliness

- **Identitas:** perintah soal memakai kalimat dan label lembar soal JLPT asli (もんだい untuk N5/N4, 問題 untuk N3 ke atas). Garis bawah ＿＿ memakai karakter yang sama dengan lembar ujian. Hasil memakai istilah yang Rizky akan lihat di sertifikatnya.
- **Titik fokus:** kalimat soal dengan kata yang digarisbawahi.

## Blok 4: Craftsmanship

- **C-1 PASS:** keputusan dicatat di spec (tanda [Claude]) dan ledger.
- **C-2 PASS:** semua tombol berfungsi.
- **C-4 PASS:** layar kecil, dua tema, keluar di tengah, dan galat dites.
- **C-5 PASS dengan catatan:** lihat temuan 2.

## Hasil

PASS. Temuan 1 diperbaiki. Temuan 2 dan 3 (LOW) dicatat.
