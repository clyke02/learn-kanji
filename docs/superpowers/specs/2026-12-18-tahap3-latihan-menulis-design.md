# Desain: Tahap 3 bagian 3, latihan menulis

Tanggal: 2026-12-18
Status: dikerjakan tanpa sesi tanya-jawab atas permintaan Rizky ("lanjut bagian 3, saya cek diakhir aja"). Semua keputusan **[Claude]** di bawah diperiksa Rizky di akhir.
Melanjutkan: `2026-12-05-kanji-app-design.md` dan `2026-12-18-tahap3-kamus-lengkap-design.md`.

Penanda: **[Rizky]** = diputuskan Rizky. **[Claude]** = keputusan Claude, boleh dikoreksi.

---

## 1. Tujuan

Rizky ingin bisa menulis kanji dengan benar, bukan asal mirip, karena urutan goresan kanji harus betul. **[Rizky]**

- Animasi goresan, lalu menjiplak, bayangan samar, dan kotak kosong. **[Rizky]**
- Urutan dan arah tiap goresan dicek. **[Rizky]**
- Muncul di pengenalan kanji baru dan di detail kanji. **[Rizky]**
- Kartu ulangan menulis tidak dibuat. **[Rizky]**

**Bukan bagian ini**
- Kartu SRS menulis atau skor menulis yang tersimpan. **[Rizky]**
- Pengenalan tulisan tangan untuk mencari kanji di kamus. **[Claude]**
- Menulis kata utuh (lebih dari satu kanji). **[Claude]**

**Gagal walaupun jalan secara teknis**
- Goresan yang jelas benar ditolak berkali-kali di HP, sehingga latihan jadi menyebalkan.
- Urutan salah yang jelas (misalnya 十 ditulis tegak dulu) tetap diterima.

## 2. Data goresan

- **Sumber:** KanjiVG rilis `r20260714`, berkas `kanjivg-20260714.xml.gz` (3,6 MB), lisensi CC BY-SA 3.0. Berisi 6.703 karakter. Tiap goresan adalah satu `<path>` SVG berurutan `-s1`, `-s2`, dan seterusnya, dalam kotak 109 × 109. **[Claude]**
- **Cakupan (diukur):**
  - Semua 2.211 kanji jalur punya data, dan jumlah goresannya sama persis dengan KANJIDIC2.
  - Dari 13.108 kanji kamus, 6.417 punya data goresan.
  - Kanji tanpa data tetap bisa dibuka; tombol latihannya saja yang tidak muncul.
- **Normalisasi di pipeline [Claude]:**
  - Perintah path KanjiVG yang dipakai hanya `M m C c S s`, termasuk koordinat berulang tanpa huruf perintah.
  - Pipeline mengubah semuanya menjadi bentuk absolut `M x,y C x1,y1 x2,y2 x,y …`, dibulatkan 2 desimal.
  - Dengan begitu, aplikasi cukup memahami dua perintah.
- **Tabel baru:**
  ```sql
  kanji_stroke(literal TEXT NOT NULL REFERENCES kanji, pos INTEGER NOT NULL, path TEXT NOT NULL,
               PRIMARY KEY(literal, pos)) WITHOUT ROWID
  ```
  - Diisi untuk kanji yang ada di tabel `kanji`. `pos` mulai dari 1.
  - Tambahan ukuran sekitar 6–7 MB.
- **Pemeriksaan build (pelanggaran = build gagal) [Claude]:**
  - Kanji jalur tanpa data goresan.
  - Kanji jalur yang jumlah goresannya beda dengan KANJIDIC2.
  - Path yang bukan hasil normalisasi.
- **Laporan build:** jumlah kanji yang punya data goresan.
- **Atribusi:** KanjiVG (Ulrich Apel, CC BY-SA 3.0) ditambahkan ke halaman Tentang.

## 3. Pengalaman di aplikasi

### 3.1 Pintu masuk
- **Detail kanji:** tombol garis "Latihan menulis", di atas tombol edit arti. Hanya muncul kalau ada data goresan. **[Claude]**
- **Pengenalan kanji baru:** tombol garis "Latihan menulis" di bawah arti dan bacaan, sebelum kolom mnemonik.
  - Latihan ini opsional: tombol Lanjut sesi tidak menunggu latihan. **[Claude]**
  - Alasannya: sesi harian tetap cepat. Rizky bisa menulis setiap kanji baru kalau mau.

### 3.2 Layar latihan
Satu layar, empat langkah. Langkah dipilih lewat tombol segmen di atas kotak, dan bisa dilompati. **[Claude]**

```
┌───────────────────────────────┐
│ ←  休                          │
│ [Urutan][Jiplak][Samar][Kosong]│
│ Tulis di atas kanji abu-abu.   │
│ ┌───────────────────────────┐ │
│ │      kotak genko besar      │ │
│ │   (garis bantu putus-putus) │ │
│ └───────────────────────────┘ │
│ Goresan 2 dari 6               │
│ Itu goresan ke-4. Sekarang     │
│ goresan ke-2.                  │
│                                │
│ [ Ulangi ]                     │
│ [ Lanjut ke Samar ]  (setelah selesai)
└───────────────────────────────┘
```

| Langkah | Kotak menampilkan | Teks bantuan |
|---|---|---|
| Urutan | Goresan digambar satu per satu dengan animasi. Nomor goresan kecil di titik awal tiap goresan. | "Perhatikan urutan dan arah goresan." |
| Jiplak | Seluruh kanji abu-abu jelas. | "Tulis di atas kanji abu-abu." |
| Samar | Seluruh kanji sangat tipis. | "Bayangannya hampir hilang. Tulis dari ingatan." |
| Kosong | Hanya kotak. | "Tulis dari ingatan." |

- **Urutan:** tombol "Putar ulang" dan "Mulai menulis" (ke Jiplak).
- **Langkah menulis:**
  - Tombol "Ulangi" mengosongkan kotak.
  - Setelah semua goresan benar, muncul tombol "Lanjut ke Samar" atau "Lanjut ke Kosong". Di langkah Kosong tombolnya "Selesai", yang menutup layar.
- **Goresan yang diterima** langsung digambar ulang sebagai goresan rapi milik KanjiVG dengan warna tinta. Ini cara umum aplikasi latihan menulis, dan bentuk rapi itulah yang ingin diingat. **[Claude]**
- **Goresan yang ditolak** hilang dari kotak, dan alasannya muncul di bawah kotak:

  | Kasus | Pesan |
  |---|---|
  | Arah terbalik | "Arah goresan ke-N terbalik." |
  | Urutan salah | "Itu goresan ke-M. Sekarang goresan ke-N." |
  | Tidak mirip | "Belum pas dengan goresan ke-N. Coba lagi." |

- **Petunjuk:** setelah 2 kali salah pada goresan yang sama, goresan itu tampil tipis dengan titik awal berwarna shu, sampai goresan itu benar. **[Claude]**
- **Selesai:** "Selesai tanpa salah." atau "Selesai, N kali salah." Tidak disimpan. **[Rizky]**
- **Sentuhan kecil:** sentuhan tanpa gerakan (kurang dari 2 titik) diabaikan, tanpa pesan.
- **Tata letak:**
  - Kotak berukuran sisi terkecil dari (lebar − 48, tinggi layar × 0,5), dan tidak di dalam area yang bisa di-scroll, supaya menulis tidak menggeser layar.
  - Di layar kecil, teks dan tombol berada di area yang bisa di-scroll di bawah kotak.

### 3.3 Visual
Memakai bahasa visual yang sudah ada **[Claude]**:
- Kotak genko dengan tepi `genko` dan garis bantu `genkoGuide`.
- Tinta `ink`.
- Bayangan jiplak `muted` 35%, bayangan samar `muted` 12%.
- Titik petunjuk `shu`.
- Goresan berujung bulat, tebal 3,2% sisi kotak.

Tidak ada warna baru, gradasi, bayangan, atau ikon dekoratif.

## 4. Pemeriksaan goresan (domain, Dart murni)

Semua koordinat dalam satuan KanjiVG (0–109). Goresan pengguna dikonversi dari piksel kotak. **[Claude]**

1. Goresan pengguna dan goresan acuan di-resample menjadi 24 titik berjarak sama sepanjang lintasan.
2. **Skor** = rata-rata jarak titik ke titik dengan urutan yang sama. **Skor terbalik** = sama, tetapi goresan pengguna dibalik arahnya.
3. Batas toleransi `T = 16` satuan (sekitar 15% sisi kotak).
4. Hanya goresan acuan yang belum ditulis (nomor ≥ yang diharapkan, `N`) yang dibandingkan. Keputusannya:
   - **Diterima:** skor `N` ≤ T, dan tidak ada goresan lain yang skornya lebih dari 3 satuan lebih baik.
   - **Urutan salah (M):** goresan lain `M` punya skor ≤ T dan lebih baik dari skor `N` dengan selisih lebih dari 3. Selisih ini mencegah goresan sejajar yang berdekatan (misalnya di 書) dianggap salah urut.
   - **Arah terbalik:** skor terbalik `N` ≤ T dan lebih kecil dari skor `N`.
   - **Tidak mirip:** selain itu.

Konstanta T dan selisih 3 dipilih tanpa uji di HP. Kalau terlalu ketat atau longgar, cukup ubah satu angka. **[Claude]**

## 5. Pendekatan yang dipertimbangkan

| Pendekatan | Untung | Rugi | Keputusan |
|---|---|---|---|
| **A. Path KanjiVG dinormalisasi di pipeline, digambar dengan `Path` Flutter, pemeriksaan di Dart murni** | Animasi halus lewat `PathMetric.extractPath`. Parser di aplikasi hanya 2 perintah. Data sekitar 6 MB. | Logika normalisasi SVG di pipeline (diuji). | **Dipilih [Claude]** |
| B. Pipeline menyimpan polyline titik jadi | Aplikasi tanpa parser | Data lebih besar, animasi patah-patah, perlu parameter sampling | Ditolak |
| C. Paket pengenal tulisan (mis. ML Kit Digital Ink) | Mengenali karakter | Tidak mengecek urutan atau arah goresan, model diunduh dari internet (aplikasi harus offline) | Ditolak |

Tidak ada dependensi baru di aplikasi.

## 6. Pengujian

- **Pipeline:**
  - Normalisasi `m c s S`, koordinat berulang, dan refleksi titik kontrol `s`.
  - Urutan goresan.
  - Tabel terisi.
  - Pemeriksaan build gagal kalau kanji jalur tidak punya data atau jumlah goresannya beda.
- **Domain:**
  - Parser path.
  - Resample.
  - Pemeriksa: diterima, terbalik, urutan salah pada 十, tidak mirip, dan goresan sejajar yang berdekatan tetap diterima.
- **Repository:**
  - Path goresan 十 di `content.db` asli.
  - Kanji tanpa data menghasilkan daftar kosong.
  - `KanjiDetail.hasStrokes`.
- **Layar:**
  - Menggambar dengan gestur pada 十: urutan salah, lalu benar, lalu selesai.
  - Petunjuk muncul setelah 2 salah.
  - Tombol hilang untuk kanji tanpa data.
  - Tombol ada di pengenalan kanji baru.
  - Layout di layar kecil.

## 7. Diserahkan ke pembuat
- Durasi animasi per goresan, kira-kira 250 ms + 6 ms per satuan panjang, dengan jeda 150 ms antar goresan.
- Posisi nomor goresan, sedikit di luar titik awal.
- Pembagian widget, dengan layar maksimal sekitar 100 baris.
