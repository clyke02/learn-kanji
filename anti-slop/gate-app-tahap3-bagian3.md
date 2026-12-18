# Gate antislop: aplikasi tahap 3 bagian 3 (latihan menulis)

Tanggal: 2026-12-18. Mode: DURING.

Arah tetap dari spec 10.1 tahap 1: kertas dan tinta, aksen merah cap, kotak 原稿用紙. Dial ENERGY 1, RHYTHM 1, MOTION 1. Tidak ada token warna, huruf, atau aset baru.

**Layar yang diperiksa:**
- Layar latihan menulis, keempat langkah (Urutan, Jiplak, Samar, Kosong), tema terang dan gelap.
- Tombol "Latihan menulis" di detail kanji.
- Tombol "Latihan menulis" di pengenalan kanji baru.
- Entri KanjiVG di Tentang.

**Cara memeriksa visual:** layar dirender ke PNG dengan font asli lewat test golden sementara (sudah dihapus). Kasus yang dirender:
- Urutan 休 (terang).
- Jiplak 十 setelah satu goresan.
- Kosong 十 setelah dua kali salah (gelap).

## Temuan dan perbaikan

| # | Prioritas | Aturan | Temuan | Status |
|---|---|---|---|---|
| 1 | MEDIUM | R-06 | Nomor goresan di animasi memakai font bawaan, bukan Literata. Ukurannya juga terlalu besar (±23 px), sehingga nomor 5 dan 6 di 休 bertumpuk di atas tinta, karena dua sapuan 木 mulai dari titik yang sama. | Diperbaiki: font tema dan 4,5% sisi kotak. Posisi dipilih bebas dari nomor lain dan tinta, lalu dijepit ke dalam kotak. Diuji di `stroke_numbers_test` (RED→GREEN). |
| 2 | LOW | R-32 | Kotak menulis tidak punya label untuk pembaca layar. | Diperbaiki: `Semantics` "Kotak menulis {kanji}", diuji. Menulis tetap butuh sentuhan; tombol dan segmen bisa dijangkau seperti biasa. |
| 3 | LOW | R-35 | APK rilis 130,2 MB (sebelumnya 125,7 MB). `content.db` 177 MB karena tabel `kanji_stroke`. Batas toleransi pemeriksa goresan belum dicoba dengan jari di HP. | Dicatat untuk Rizky: coba di HP. Kalau goresan benar sering ditolak atau yang salah lolos, cukup ubah `strokeTolerance` (16) di `stroke_checker.dart`. |

## Blok 1: Hard Gate

- **R-02 PASS:** tidak ada em dash di file baru.
- **R-03 PASS:** `layout_test` membuka layar latihan 休 di 320 × 568 dengan teks 1,3×, terang dan gelap, keempat langkah, digulir sampai tombol terakhir. Tanpa overflow. Kotak berukuran `min(lebar − 48, tinggi × 0,5)` dan berada di luar area gulir, jadi menulis tidak menggeser layar.
- **R-17, R-18, R-36, R-38 PASS:** atribusi KanjiVG (Ulrich Apel, CC BY-SA 3.0) di Tentang. Tidak ada klaim angka.
- **R-23 PASS:** tidak ada aset gambar atau ikon baru. Goresan digambar dari data.
- **R-24 PASS:** dua tombol baru membuka layar yang ada. Tombol disembunyikan kalau kanji tidak punya data goresan (test: 咖).
- **R-25 PASS:** teks salah memakai `shu`, kontras 5,83 di terang dan 5,6 di gelap. Teks bantuan `muted` 6,42 / 7,70.
- **R-26 PASS:** semua kontrol dites, yaitu segmen langkah, Putar ulang, Mulai menulis, Ulangi, Lanjut ke Samar/Kosong, dan Selesai.
- **R-27 PASS:** keadaan memuat, galat dengan tombol coba lagi (`AsyncStateView`), dan kosong ("Urutan goresan untuk kanji ini belum ada."). Pesan untuk arah terbalik, urutan salah, dan tidak mirip. Sentuhan tanpa gerak, jari kedua, dan gestur yang dibatalkan sistem dites.
- **R-32, R-39 PASS dengan catatan:** lihat temuan 2.
- **R-33 PASS:** semua perubahan ditulis di source.
- **R-34 PASS:** terang dan gelap dites. Tidak ada `Color(0x` baru.
- **R-35 PASS dengan catatan (temuan 3):**
  - `flutter test` 206/206 dan `flutter analyze` bersih.
  - `flutter build apk --release` sukses, ditandatangani `CN=Kanji`.
  - Pipeline 118/118, build 0 pelanggaran.
- **R-37 PASS:** arah dan dial tetap.
- **R-28, R-40:** tidak berlaku.

## Blok 2: Purpose-Gate

- **R-01, R-07, R-10, R-12, R-13 PASS:** tanpa gradien, kaca, bayangan, atau glow. Garis bantu putus-putus adalah garis kotak genko yang sudah ada, yang dipakai untuk menempatkan goresan, bukan tekstur.
- **R-04 PASS:** tanpa ikon.
- **R-11 PASS:** segmen memakai bentuk bawaan, seperti pemilih tema di Pengaturan.
- **R-19 PASS:** animasi urutan berjalan sekali saat dibuka, dan diulang hanya lewat "Putar ulang". Gerak ini adalah isi pelajaran (urutan dan arah goresan), bukan dekorasi.

## Blok 3: Liveliness

- **Dial MOTION 1:** satu-satunya gerak adalah animasi goresan, yang memang fungsinya.
- **Titik fokus:** kotak menulis.
- **Aksen:** merah cap kini juga dipakai untuk pesan goresan salah dan titik petunjuk (selain `grade_bar`). Alasannya, merah cap berarti koreksi (赤ペン), dan hanya muncul saat ada kesalahan.

## Blok 4: Craftsmanship

- **C-1 PASS:** keputusan dicatat di spec (tanda [Claude]) dan ledger.
- **C-2 PASS:** semua tombol berfungsi.
- **C-4 PASS:** keadaan kosong, galat, dan layar kecil dites.
- **R-15, R-16, R-30 PASS:** teks pendek dan spesifik ("Itu goresan ke-4. Sekarang goresan ke-2.").

## Hasil

PASS. Temuan 1 dan 2 diperbaiki. Temuan 3 (LOW) perlu dicoba di HP.
