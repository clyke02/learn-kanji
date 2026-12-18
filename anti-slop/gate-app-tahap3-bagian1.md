# Gate antislop: aplikasi tahap 3 bagian 1

Tanggal: 2026-12-18. Mode: DURING. Arah: spec 10.1 tahap 1 (kertas dan tinta, aksen merah cap, kotak 原稿用紙), dial ENERGY 1 / RHYTHM 1 / MOTION 1. Tidak ada token warna, huruf, atau komponen baru.

Layar yang diperiksa (disentuh Task 7–8): kamus (pesan kanji yang tidak ada, hasil kanji level 0 dan kata JMdict), detail kanji level 0, detail kata JMdict (termasuk kata kana saja dan arti Inggris 1.725 karakter), status level di Hari ini (N1), dan Tentang (atribusi JMdict, jumlah kanji).

## Temuan dan perbaikan

| # | Prioritas | Aturan | Temuan | Status |
|---|---|---|---|---|
| 1 | LOW | R-35 | APK rilis 125,7 MB (perkiraan spec ±90 MB) karena `content.db` 159 MB. Saat pertama dibuka setelah pasang atau update, aplikasi menyalin `content.db` dari aset ke penyimpanan HP di balik layar splash. Belum dicoba di HP. | Dicatat untuk Rizky: coba pasang di HP dan perhatikan lama splash pertama. Kalau lambat atau gagal, salinan perlu dipecah per bagian (di luar cakupan bagian ini). |

## Blok 1: Hard Gate

- R-02 PASS: `grep "—" lib` kosong.
- R-03 PASS: `layout_test` (320 × 568, teks 1,3×, terang dan gelap) membuka detail kanji level 0 (嘘), detail kata JMdict (朝凪|あさなぎ), dan hasil kamus serta detail 落ちる|おちる (arti Inggris terpanjang di data, 1.725 karakter), semuanya digulir sampai tombol terakhir. Tanpa overflow. Test tahap 2 tetap hijau.
- R-17, R-18, R-36, R-38 PASS: jumlah "2.211 kanji N5 sampai N1" di Tentang sama dengan isi `content.db` (79 + 166 + 367 + 367 + 1.232). Tidak ada klaim lain.
- R-23 PASS: tidak ada aset gambar atau ikon baru. Font hanya diperluas subset-nya (Noto Serif JP 2 × 3,0 MB, Klee One 5,0 MB).
- R-24 PASS: tidak ada tautan navigasi baru.
- R-25 PASS: tidak ada perubahan di `lib/core/theme`, jadi kontras sama dengan gate tahap 2 (muted 6,42 / 7,70 di latar). Pesan kamus memakai `mutedStyle`.
- R-26 PASS: kontrol yang tampil di layar baru sudah ada dan dites: "Tambahkan ke hafalan" di detail kanji level 0, baris hasil kamus level 0 membuka detail, "Edit arti dan bacaan" di detail kata JMdict.
- R-27 PASS: kamus kini punya keadaan "kanji tidak ada di data" (`仝 tidak ada di data kamus.`), baik bersama hasil lain (`朝仝`) maupun sendirian (`仝`, tidak tergantikan oleh "Tidak ditemukan"). Detail kata kana saja tampil tanpa daftar kanji. Kanji mirip dan contoh kosakata disembunyikan kalau kosong.
- R-32, R-39 PASS: tidak ada kontrol baru. Pesan kamus berupa teks biasa yang terbaca pembaca layar.
- R-33 PASS: semua perubahan ditulis di source.
- R-34 PASS: terang dan gelap dites di `layout_test`. `grep "Color(0x" lib` hanya di `colors.dart`.
- R-35 PASS dengan catatan (temuan 1): `flutter test` 168/168, `flutter analyze` bersih, `flutter build apk --release` sukses dan ditandatangani `CN=Kanji` (apksigner). Belum dijalankan di HP.
- R-37 PASS: arah dan dial tetap dari spec 10.1.
- R-28, R-40: tidak berlaku.

## Blok 2: Purpose-Gate

- R-01, R-07, R-10, R-12, R-13 PASS: tanpa gradien, grid latar, kaca, bayangan, atau glow.
- R-04 PASS: tanpa ikon baru. Pesan "tidak ada di data kamus" tidak diberi ikon peringatan, karena itu informasi, bukan galat.
- R-08, R-09, R-31 PASS: label "di luar jalur belajar" teks biasa, bukan kapsul. Baris hasil level 0 tidak menampilkan teks level sama sekali, alih-alih "N0" yang tidak bermakna.

## Blok 3: Liveliness

- Dial diikuti: tanpa gerak baru.
- Titik fokus tidak berubah: kamus = kolom cari, detail = kotak 原稿用紙.
- Satu aksen: merah cap tetap hanya di `grade_bar.dart` (`grep ".shu" lib/presentation`).

## Blok 4: Craftsmanship

- C-1 PASS: setiap keputusan tercatat di ledger (label level 0, urutan hasil, pesan karakter yang tidak ada).
- C-3, C-5 PASS: teks Tentang diperbarui dari "979 kanji N5 sampai N2" agar sesuai data.
- R-15, R-16, R-30 PASS: teks baru pendek dan spesifik, tanpa buzzword.

## Hasil

PASS. Temuan 1 (LOW) dicatat sebagai risiko yang perlu dicoba di HP.
