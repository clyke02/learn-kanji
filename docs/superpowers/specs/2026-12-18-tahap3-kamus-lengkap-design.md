# Desain: Tahap 3 bagian 1, kamus lengkap dan kanji N1

Tanggal: 2026-12-18
Status: menunggu persetujuan Rizky
Melanjutkan: `2026-12-05-kanji-app-design.md`. Semua keputusan di sana tetap berlaku kecuali yang diubah di sini.

Penanda: **[Rizky]** = diputuskan Rizky. **[Claude]** = keputusan Claude, boleh dikoreksi.

---

## 1. Latar belakang

Rizky sering menemukan kanji dari judul lagu dan dialog, misalnya 朝凪. Kamus sekarang hanya berisi kanji N5–N2 dan kosakata JLPT, jadi 凪 (N1) tidak ditemukan dan dilewati tanpa pesan. **[Rizky]**

## 2. Gambaran tahap 3

Tahap 3 dipecah menjadi enam bagian. Tiap bagian punya rancangan, plan, dan branch sendiri, dan dikerjakan berurutan 1 → 3 → 4 → 5, lalu 6 dan 2. **[Rizky]**

| # | Bagian | Ringkasan keputusan |
|---|---|---|
| 1 | Kamus lengkap dan kanji N1 masuk jalur | Dokumen ini. |
| 2 | Kosakata N1 masuk jalur belajar | Butuh terjemahan Indonesia untuk ribuan kata. |
| 3 | Latihan menulis | Animasi goresan, lalu menjiplak, bayangan samar, dan kotak kosong. Urutan dan arah tiap goresan dicek. Muncul di pengenalan kanji baru dan di detail kanji. Kartu ulangan menulis tidak dibuat. **[Rizky]** |
| 4 | Kalimat contoh | Sumber kalimat (kandidat: Tatoeba) disaring per level. |
| 5 | Ujian per level | Gaya JLPT, full bahasa Jepang (漢字読み, 表記, lalu 文脈規定 kalau pengecohnya bisa dijamin). Lulus ±70%. Kalau gagal, kanji dan kata yang salah dijadwalkan ulang di FSRS, kartu baru level berikutnya dikunci, dan ujian bisa diulang setelah kartu-kartu itu diulang. **[Rizky]** |
| 6 | Grammar | Bentuknya diputuskan saat bagian ini dimulai. |

Ini mengubah non-goals di spec lama: latihan menulis dan grammar kini masuk rencana.

## 3. Tujuan bagian 1

- Semua kanji yang terlihat di dunia nyata bisa dicari di kamus. Tidak ada lagi kanji yang hilang tanpa pesan.
- Semua kata di JMdict bisa dicari, termasuk 朝凪 (あさなぎ).
- Kanji N1 (1.232) masuk jalur belajar setelah N2. **[Rizky]**
- Kanji apa pun dari kamus, termasuk di luar N1, bisa dimasukkan ke antrean belajar dengan tombol yang sudah ada ("Tambahkan ke hafalan"). **[Rizky]**

**Bukan bagian ini**
- Kosakata N1 sebagai kartu (bagian 2).
- Arti Indonesia untuk kata dan kanji di luar jalur.
- Kata JMdict sebagai kartu.

## 4. Data

### 4.1 Sumber

| Data | Sumber | Lisensi |
|---|---|---|
| Semua kanji (13.108) | KANJIDIC2, sudah dipakai | CC BY-SA 4.0 (EDRDG) |
| Level kanji, termasuk N1 | `kanji.json` (daftar Waller), sudah dipakai; hanya `jlpt_new` | sama seperti sekarang |
| Kata (219.533 entri) | **JMdict_e** dari `ftp.edrdg.org`, baru | CC BY-SA 4.0 (EDRDG) |

JMdict ditambahkan ke `SOURCES` di pipeline dan ke halaman lisensi aplikasi.

### 4.2 Kanji

- Tabel `kanji` berisi **semua** kanji KANJIDIC2.
- `level` 5–1 untuk kanji jalur belajar. **`level = 0` berarti di luar jalur.**
- `learn_order` hanya diisi untuk level 5–1 dan bernilai NULL untuk level 0. SQLite mengizinkan banyak NULL di kolom UNIQUE.
- `learn_order()` di pipeline memproses level 5, 4, 3, 2, lalu 1. N1 ditaruh setelah N2 dengan aturan urutan yang sama (komponen dulu, lalu frekuensi).
- **Bacaan utama** memakai logika yang ada, yaitu dari kosakata JLPT. Kanji N1 yang tidak mendapat bacaan dari kosakata JLPT diambil dari kata "umum" JMdict. Kalau masih tidak ada juga, dipakai fallback yang sudah ada: on dan kun pertama dari KANJIDIC. Kanji level 0 langsung memakai fallback ini. **[Claude]**
- **Komponen:** diambil dari KRADFILE untuk semua kanji. **Kanji mirip** hanya dihitung untuk kanji jalur.
- **Arti Indonesia:**
  - Kanji N1 diterjemahkan dengan alur `todo`/`translations` yang sama, dalam sekitar 7 batch berisi 200 kanji. Arti yang ragu diberi `perlu_cek`.
  - Kanji level 0 hanya memakai arti Inggris. **[Claude]**
- `kanji_fts` memuat semua kanji.

### 4.3 Kata

- Kata JMdict masuk ke tabel `vocab` yang sudah ada. Nilainya: `in_path = 0`, `level = 0`, `learn_order` NULL. Satu kolom baru ditambahkan: `common`, berisi 1 kalau entri punya tanda `news1`, `ichi1`, `spec1`, atau `gai1`.
- **ID kata:** `written|reading`, sama seperti sekarang. `written` adalah bentuk kanji pertama, atau bacaan pertama kalau kata itu hanya ditulis dengan kana. Bentuk lain disimpan di `variants`.
- **Kata ganda:**
  - Kalau ID JMdict sama dengan kata JLPT, baris JLPT yang dipakai dan entri JMdict dibuang. Level, arti Indonesia, dan pengecohnya tetap utuh. **[Claude]**
  - Beberapa entri JMdict dengan ID sama digabung jadi satu baris, dan artinya disambung.
- **Arti:** gloss Inggris per arti, disambung dengan ` / `.
- **Kata kana saja:** ikut dimuat supaya bisa dicari (mis. ありがとう). Tidak ada tabel `vocab_kanji` untuk kata ini.
- `vocab_kanji` diisi untuk semua kata ber-kanji. Daftar kanji di detail kata tetap jalan, dan kanji level 0 bisa diketuk karena sekarang punya arti.
- `vocab_fts` memuat semua kata, dengan romaji dari `to_romaji`.

### 4.4 Pemeriksaan pipeline

- Semua pemeriksaan lama tetap berlaku untuk jalur belajar. Kueri yang menyangkut jalur dibatasi `level > 0` atau `in_path = 1`.
- **Pemeriksaan baru:**
  - Setiap kanji yang muncul di kata JMdict ada di tabel `kanji`.
  - Setiap kanji N1 punya bacaan utama dan `learn_order`.
  - Urutan level tidak naik di tengah `learn_order`, termasuk N1.
  - Jumlah baris `kanji_fts` dan `vocab_fts` sama dengan tabelnya.

### 4.5 Font

- Subset Noto Serif JP dan Klee One diperluas ke semua karakter di kanji jalur dan semua kata JMdict. Jumlahnya sekitar 6.000 kanji.
- Kanji yang lebih langka, yaitu yang hanya ada di KANJIDIC dan tidak muncul di kata mana pun, memakai font bawaan Android. **[Claude]**
- Perkiraan ukuran font naik sekitar 10 MB.

### 4.6 Ukuran

Dari prototipe: tabel kata plus FTS berukuran 39 MB, atau 19 MB terkompres. APK diperkirakan naik dari 61,5 MB menjadi sekitar 90 MB, dan `content.db` di HP sekitar 45 MB. Rizky tidak keberatan. **[Rizky]**

## 5. Aplikasi

### 5.1 Jalur belajar

- Semua kueri jalur kanji di `DriftContentRepository` memakai `learn_order IS NOT NULL` atau `level > 0`. Kuerinya: `_nextKanji`, `_activeLevel`, `levelProgress`, dan `levelTotals`. Kanji level 0 tidak pernah muncul sebagai kartu baru dengan sendirinya.
- **Antrean prioritas menerima kanji level 0** (`_existing` sudah hanya memeriksa keberadaan di `content.kanji`). Kartunya berjalan normal: jatuh tempo, detail, dan sesi tetap jalan karena kanjinya ada di tabel.
- Kanji level 0 yang sudah punya kartu **tidak dihitung** di progres level mana pun. **[Claude]**
- Rem kosakata (`vocabQueueLimit`) tidak berubah. Kanji N1 baru masuk setelah N2, dan rem tetap berlaku.
- Kartu dan antrean pengguna yang sudah ada tidak berubah. Tidak ada migrasi `user.db`.

### 5.2 Hari ini dan Progres

- Level N1 muncul otomatis di status level (Hari ini) dan di baris level Progres, karena keduanya membaca peta level dari repository.
- Baris Kosakata di Progres tetap hanya level yang punya kata `in_path`.

### 5.3 Kamus

- **Input berisi kanji:**
  - Setiap karakter yang ada di tabel `kanji` tampil, termasuk level 0.
  - Karakter yang tidak ada sama sekali (di luar KANJIDIC) tampil sebagai satu baris "凪 tidak ada di data kamus.", jadi tidak hilang tanpa pesan.
- **Urutan hasil kanji:** cocok lewat bacaan utama, lalu jalur belajar sebelum level 0, lalu `learn_order`, lalu frekuensi KANJIDIC.
- **Urutan hasil kata:** `in_path` dulu, lalu `learn_order`, lalu `common`, lalu level, lalu ID. Batas 50 hasil tetap.
- Label "di luar jalur belajar" yang sudah ada dipakai juga untuk kanji level 0 dan kata JMdict.

### 5.4 Detail

- **Detail kanji level 0:**
  - Label level berbunyi "di luar jalur belajar", menggantikan "N5"–"N1".
  - Menampilkan arti Inggris, semua bacaan, komponen, dan jumlah goresan.
  - "Kanji mirip" dan "Contoh kosakata" disembunyikan kalau kosong.
  - Tombol "Tambahkan ke hafalan" tetap ada.
- **Detail kata JMdict:** layar detail kosakata yang sudah ada, dengan level "di luar jalur belajar", arti Inggris, dan daftar kanji. Status baca/tulis menampilkan teks yang sudah ada: "Kata ini hanya ada di kamus, tidak masuk jalur belajar." Tombol edit arti tetap bisa dipakai.

## 6. Kinerja

- Pencarian kata berinput kanji memakai `LIKE '%…%'` pada sekitar 220 ribu baris. Plan harus mengukur waktunya di emulator atau perangkat.
- Kalau terlalu lambat (lebih dari ±150 ms per ketikan), solusinya indeks trigram atau FTS pada kolom `written`. Keputusannya diambil dari hasil ukur. **[Claude]**
- Pemasangan `content.db` (salin aset ±45 MB saat versi berubah) tetap memakai file sementara lalu rename. Layar memuat sudah ada.

## 7. Pengujian

- **Pipeline:**
  - Fixture kecil JMdict: entri kanji, entri kana saja, entri yang sama ID-nya dengan kata JLPT, dan dua entri dengan ID sama.
  - Fixture kanji N1 dan kanji level 0.
  - Pemeriksaan baru di 4.4.
- **Aplikasi:**
  - Kanji level 0 tidak muncul di `nextNewCards`, tapi muncul kalau ada di antrean prioritas.
  - Progres level tidak menghitung kanji level 0.
  - Kamus menemukan 凪 dan 朝凪.
  - Karakter di luar data menampilkan pesan.
  - Urutan hasil kata mendahulukan jalur dan kata umum.
  - Detail kanji level 0 dan detail kata JMdict tampil di layar 320 dp dengan teks 1,3×.
- **Gate antislop** untuk layar yang disentuh (kamus, detail kanji, detail kata), seperti tahap 2.

## 8. Risiko

| Risiko | Penanganan |
|---|---|
| Pencarian berinput kanji lambat di HP | Ukur dulu (6), indeks kalau perlu. |
| Terjemahan 1.232 kanji N1 memakan waktu | Dikerjakan per batch. Jalur N1 tetap jalan memakai arti Inggris sampai batchnya selesai. |
| Arti JMdict panjang memenuhi layar | Detail menampilkan arti lengkap. Baris hasil kamus memotong ke satu atau dua baris, seperti sekarang. |
| Lisensi CC BY-SA | Atribusi EDRDG di halaman Tentang, sama seperti KANJIDIC. |
