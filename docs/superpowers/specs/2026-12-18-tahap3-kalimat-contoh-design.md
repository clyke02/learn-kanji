# Desain: Tahap 3 bagian 4, kalimat contoh

Tanggal: 2026-12-18
Status: dikerjakan tanpa sesi tanya-jawab. Rizky melanjutkan pola bagian 3 ("saya cek diakhir aja"), dan semua keputusan **[Claude]** diperiksa di akhir.
Melanjutkan: `2026-12-05-kanji-app-design.md` dan rancangan tahap 3 bagian 1 dan 3.

Penanda: **[Rizky]** = diputuskan Rizky. **[Claude]** = keputusan Claude, boleh dikoreksi.

---

## 1. Tujuan

- Setiap kata punya kalimat contoh, supaya arti dan pemakaiannya terlihat dalam konteks. Rizky sering belajar dari dialog dan lirik lagu.
- Sumber kalimatnya Tatoeba, disaring per level. **[Rizky]**
- Data kalimat menyimpan letak kata di dalam kalimat. Bagian 5 (ujian 文脈規定) bisa memakainya untuk soal isian tanpa memproses ulang korpus. **[Claude]**

**Bukan bagian ini**
- Furigana atau bacaan per kata di kalimat. **[Claude]**
- Kalimat sebagai kartu SRS. **[Claude]**
- Kalimat di detail kanji. Detail kanji sudah punya contoh kata, dan setiap kata itu bisa dibuka untuk melihat kalimatnya. **[Claude]**
- Menerjemahkan kalimat ke bahasa Indonesia. **[Claude]**

**Gagal walaupun jalan secara teknis**
- Kata N5 diberi kalimat penuh kanji N1. Pemula tidak bisa membacanya.
- Kata yang ditandai di kalimat ternyata kata lain, atau tanda jatuh di tempat yang salah.

## 2. Data

### 2.1 Sumber [Claude]
- **Tanaka Corpus** (`examples.utf.gz` dari EDRDG, bagian dari Tatoeba, lisensi CC BY 2.0 FR).
  - Berisi 151.808 pasangan kalimat Jepang–Inggris.
  - Tiap kalimat punya baris B yang mendaftar katanya: `kata(bacaan)[sense]{bentuk di kalimat}~`. Tanda `~` berarti contoh yang sudah dicek baik.
  - Kalimat bisa ditautkan ke kata tanpa pemisah kata (MeCab dan sejenisnya).
- **Terjemahan Indonesia dari Tatoeba:** `jpn_sentences.tsv.bz2`, `ind_sentences.tsv.bz2`, dan `jpn-ind_links.tsv.bz2`.
  - ID kalimat di Tanaka sudah tidak cocok dengan ID Tatoeba sekarang, jadi pencocokan memakai teks Jepang yang persis sama.
  - Hasilnya 2.633 kalimat Tanaka punya terjemahan Indonesia. Sisanya memakai bahasa Inggris.

### 2.2 Menautkan kalimat ke kata
- Tiap token B dicocokkan ke tabel `vocab`:
  - **Ada bacaan:** pasangan (tulisan, bacaan) harus sama. Bacaan kata boleh salah satu dari bacaan yang dipisah `; `.
  - **Tanpa bacaan:** cukup tulisannya sama.
  - **Lebih dari satu kata cocok:** kata jalur didahulukan, lalu kata JLPT, lalu ID terkecil.
  - **Token `(#nomor)`** (partikel dengan nomor JMdict) dilewati.
- **Bentuk di kalimat** adalah isi `{...}`, atau tulisan kata itu sendiri kalau tanpa `{...}`.
  - Disimpan sebagai posisi awal dan panjang dalam satuan UTF-16 (satuan string Dart), pada kemunculan pertama.
  - Tautan yang bentuknya tidak ada di kalimat dibuang. Ini terjadi pada 11 dari 434.392 tautan (diukur).
- **Saringan kalimat [Claude]:** panjang 6–40 karakter, dan tanpa huruf Latin.

### 2.3 Disaring per level [Claude]
- **Level kalimat** = level JLPT kanji tersulit di dalamnya (N5 = 5 … N1 = 1). Kalimat yang memuat kanji di luar jalur berlevel 0. Kalimat tanpa kanji berlevel 6.
- **Kata jalur** (level L):
  - Kalimat berlevel 0 tidak pernah dipakai.
  - Kalimat dengan level ≥ L (tidak lebih sulit dari katanya) didahulukan.
  - Kalau tidak ada, dipakai kalimat yang paling dekat levelnya. Tanpa lapis kedua ini, 1.540 kata jalur tidak punya kalimat sama sekali (diukur).
- **Kata di luar jalur** (kata JMdict, level 0): semua kalimat boleh, dan yang lebih mudah didahulukan.
- **Urutan pilihan:**
  1. Lapis (setara level dulu).
  2. Bertanda `~` dulu.
  3. Punya terjemahan Indonesia dulu.
  4. Level kalimat lebih mudah dulu.
  5. Panjang paling dekat dengan 18 karakter.
  6. Urutan di korpus.
- **Jumlah:** maksimal 3 kalimat per kata. Satu kalimat tidak dipakai dua kali untuk kata yang sama.
- **Cakupan (diukur):**
  - Kata jalur: 2.195 setara level, 1.540 dengan kalimat yang sedikit lebih sulit, dan 513 tanpa kalimat, dari total 4.248.
  - Semua kata: 30.738 kata punya tautan sebelum disaring.

### 2.4 Tabel baru
```sql
sentence(id INTEGER PRIMARY KEY, ja TEXT NOT NULL, en TEXT NOT NULL, ind TEXT)  -- ind = terjemahan Indonesia Tatoeba
vocab_sentence(vocab_id TEXT NOT NULL REFERENCES vocab, rank INTEGER NOT NULL,
               sentence_id INTEGER NOT NULL REFERENCES sentence, start INTEGER NOT NULL, len INTEGER NOT NULL,
               PRIMARY KEY(vocab_id, rank)) WITHOUT ROWID
```
- `sentence` hanya berisi kalimat yang terpakai. `id` berurutan sesuai urutan korpus, supaya build selalu sama.

### 2.5 Pemeriksaan build (pelanggaran = build gagal) [Claude]
- Posisi kata tidak sah: panjang 0, keluar dari kalimat, atau memotong pasangan surrogate UTF-16.
- Kebenaran bentuk kata diuji lewat test pipeline dan test Dart pada data asli.
- Kalimat untuk kata jalur memuat kanji di luar jalur.

**Laporan:**
- Kata jalur dengan kalimat (setara level, lebih sulit) dan tanpa kalimat.
- Jumlah kata yang punya kalimat.
- Jumlah kalimat dan berapa yang berbahasa Indonesia.

### 2.6 Font
Semua karakter kalimat Jepang (terutama tanda baca 「」、。！？) ditambahkan ke subset Noto Serif JP. Klee One tidak berubah.

## 3. Di aplikasi

- **Detail kata:**
  - Bagian "Contoh kalimat" di bawah daftar kanji penyusun, sebelum status. Maksimal 3 kalimat.
  - Tiap kalimat: teks Jepang dengan kata itu tebal (w600, warna tinta), lalu terjemahan di baris berikutnya (`mutedStyle`).
  - Kalau tidak ada kalimat, bagian ini disembunyikan.
- **Pengenalan kata baru:** satu kalimat pertama, di bawah arti dan bacaan. **[Claude]**
- **Visual:**
  - Tanpa kartu, ikon, atau garis tepi berwarna.
  - Judul bagian memakai gaya judul bagian yang sudah ada, seperti "Contoh kosakata" di detail kanji.
  - Jarak antar kalimat 12.
- **Tentang:** entri "Tanaka Corpus dan Tatoeba", dengan pemilik "Tatoeba dan kontributornya" dan lisensi CC BY 2.0 FR.

```
Contoh kalimat
彼は病気のため、学校を**休んだ**。
He was absent from school because of illness.

明日は**休み**です。
Besok libur.
```

## 4. Pendekatan yang dipertimbangkan

| Pendekatan | Untung | Rugi | Keputusan |
|---|---|---|---|
| **A. Tanaka Corpus (baris B) + terjemahan Indonesia Tatoeba lewat teks** | Tautan kata sudah ada, termasuk bentuk berubah (休んだ). Tanpa pemisah kata. | Korpus lama (151 ribu kalimat), sebagian kalimatnya kaku. | **Dipilih [Claude]** |
| B. Tatoeba penuh (249 ribu kalimat Jepang) + pemisah kata (fugashi/MeCab + UniDic) | Lebih banyak kalimat | Dependensi dan kamus besar di pipeline, penautan bentuk berubah harus dibuat sendiri dan rawan salah | Ditolak |
| C. Kalimat dari kolom contoh JMdict | Sudah ada di sumber | Sangat sedikit dan tanpa level | Ditolak |

## 5. Pengujian
- **Pipeline:**
  - Parser baris A/B (bacaan, sense, bentuk, `~`, token `#`).
  - Pencocokan Indonesia lewat teks.
  - Pilihan per kata: lapis level, kalimat berkanji di luar jalur dilarang untuk kata jalur, urutan, maksimal 3, dan offset UTF-16 untuk karakter di luar BMP.
  - Tabel terisi.
  - Pemeriksaan offset gagal kalau dirusak.
  - Charset font memuat 「 dari kalimat.
- **Repository (`content.db` asli):**
  - `休む|やすむ` punya kalimat dan bentuk yang ditandai memang ada di kalimat.
  - Kalimat untuk kata N5 tidak memuat kanji di atas N5, kalau kalimat setara level tersedia.
  - Kata tanpa kalimat menghasilkan daftar kosong.
- **Layar:**
  - Detail kata menampilkan "Contoh kalimat" dan terjemahan.
  - Kata tanpa kalimat tidak menampilkan judul itu.
  - Pengenalan kata baru menampilkan satu kalimat.
  - Layout layar kecil.
