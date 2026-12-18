# Gate antislop: aplikasi tahap 3 bagian 4 (kalimat contoh)

Tanggal: 2026-12-18. Mode: DURING.

Arah tetap dari spec 10.1 tahap 1: kertas dan tinta, aksen merah cap, kotak 原稿用紙. Dial ENERGY 1, RHYTHM 1, MOTION 1. Tidak ada token warna, huruf, atau aset baru.

**Layar yang diperiksa:**
- Bagian "Contoh kalimat" di detail kata.
- Satu kalimat tanpa judul di pengenalan kata baru.
- Entri "Tanaka Corpus dan Tatoeba" di Tentang.

**Cara memeriksa visual:** layar dirender ke PNG dengan font asli lewat test golden sementara (sudah dihapus). Kasus yang dirender:
- Detail 休む, terang dan gelap.
- Pengenalan kata baru 一, terang dan gelap.

## Temuan dan perbaikan

| # | Prioritas | Aturan | Temuan | Status |
|---|---|---|---|---|
| 1 | LOW | R-31 | Kata yang ditandai hanya dibedakan dengan ketebalan w600. Di render 1× tema terang bedanya halus; di tema gelap lebih jelas. | Dipertahankan. Merah cap khusus untuk koreksi, jadi menambah warna di sini berarti aksen kedua tanpa fungsi koreksi. Dicatat untuk Rizky: lihat di HP. Kalau terlalu samar, cukup ubah gaya `word` di `example_sentences.dart`. |
| 2 | LOW | C-5 | Terjemahan Indonesia hanya ada untuk 1.659 dari 48.124 kalimat; sisanya bahasa Inggris dari Tanaka. 510 kata jalur tidak punya kalimat sama sekali. Kalimat Tanaka juga dikenal kadang kurang alami. | Dicatat. Bagian disembunyikan kalau kata tidak punya kalimat (test: ～日). Terjemahan Inggris ditampilkan apa adanya, tanpa label bahasa, sama seperti arti Inggris di bawah arti Indonesia. |
| 3 | LOW | R-35 | APK rilis 133,4 MB (sebelumnya 130,2 MB). `content.db` 184,8 MB karena tabel `sentence` dan `vocab_sentence`. | Dicatat. |

## Blok 1: Hard Gate

- **R-02 PASS:** tidak ada em dash di file baru.
- **R-03 PASS:** `layout_test` membuka detail 日中 (terjemahan kalimat terpanjang) di 320 × 568 dengan teks 1,3×, terang dan gelap, digulir sampai tombol Edit. Tanpa overflow.
- **R-17, R-18, R-36, R-38 PASS:** atribusi Tatoeba (CC BY 2.0 FR) di Tentang. Angka di laporan build berasal dari data, tidak ditampilkan di app.
- **R-23 PASS:** tidak ada aset gambar atau ikon baru.
- **R-24, R-26 PASS:** tidak ada kontrol baru. Tombol Edit tetap berfungsi setelah bergeser ke bawah (test diperbarui).
- **R-25 PASS:** kalimat memakai warna tinta biasa, terjemahan memakai `muted` (6,42 di terang, 7,70 di gelap).
- **R-27 PASS:** kata tanpa kalimat tidak menampilkan judul kosong. Kalimat dimuat bersama detail kata, jadi keadaan memuat dan galat ikut `AsyncStateView` yang sudah ada.
- **R-32, R-39 PASS:** kalimat berupa teks biasa, terbaca oleh pembaca layar.
- **R-33 PASS:** semua perubahan ditulis di source.
- **R-34 PASS:** terang dan gelap dirender dan dites. Tidak ada `Color(0x` baru.
- **R-35 PASS dengan catatan (temuan 3):**
  - `flutter test` 215/215 dan `flutter analyze` bersih.
  - `flutter build apk --release` sukses, ditandatangani `CN=Kanji`.
  - Pipeline 126/126, build 0 pelanggaran.
- **R-37 PASS:** arah dan dial tetap.
- **R-28, R-40:** tidak berlaku.

## Blok 2: Purpose-Gate

- **R-01, R-07, R-10, R-12, R-13 PASS:** tanpa gradien, kaca, bayangan, atau glow.
- **R-04, R-09 PASS:** tanpa ikon dan badge. Judul "Contoh kalimat" memakai gaya yang sama dengan "Contoh kosakata" di detail kanji.
- **R-14 PASS:** kalimat ditulis sebagai daftar teks, bukan kartu. Di pengenalan kata baru hanya satu kalimat, tanpa judul, supaya layar belajar tetap ringan.

## Blok 3: Liveliness

- **Dial ENERGY 1:** bagian baru tidak menambah warna; tinta, ketebalan, dan warna redup sudah cukup memisahkan kalimat dari terjemahan.
- **Titik fokus:** tetap kata di kotak genko. Kalimat adalah konteks di bawahnya.

## Blok 4: Craftsmanship

- **C-1 PASS:** keputusan dicatat di spec (tanda [Claude]) dan ledger.
- **C-3 PASS:** bagian hanya muncul kalau ada kalimat.
- **C-4 PASS:** kata tanpa kalimat, layar kecil, dan kedua tema dites.
- **C-5 PASS dengan catatan:** lihat temuan 2.

## Hasil

PASS. Tiga temuan LOW dicatat; temuan 1 perlu dilihat di HP.
