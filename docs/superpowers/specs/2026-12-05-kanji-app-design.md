# Desain: Aplikasi Belajar Kanji N5–N2

Tanggal: 2026-12-05
Status: desain lengkap, menunggu persetujuan Rizky
Menggantikan: `2026-12-04-kanji-app-design.md` (gambaran besar). Semua keputusan di dokumen lama yang tidak diubah di sini tetap berlaku dan sudah disalin ke dokumen ini.

Penanda: **[Rizky]** = diputuskan Rizky. **[Claude]** = keputusan Claude, boleh dikoreksi.

---

## 1. Tujuan dan alasan

- Pemilik dan satu-satunya pengguna: Rizky.
- Alasan: ingin kerja di Jepang, butuh sertifikat **JLPT N2**. Ujian diambil bertahap (N5/N4/N3 boleh dulu) sampai N2.
- Kondisi sekarang: belajar mandiri, masih tahap hiragana/katakana lewat Duolingo. Masalah: tidak ada kamus untuk mengecek kanji, dan belum ada cara terstruktur belajar kanji.
- Aplikasi fokus ke **kanji + kosakata ber-kanji**. Tata bahasa, membaca panjang, dan mendengarkan dari sumber lain.
- Prioritas Rizky: **secepatnya bisa mulai belajar kanji**. Kosakata menyusul di tahap 2. **[Rizky]**
- Waktu belajar realistis: **30–60 menit per hari**. **[Rizky]**

## 2. Goals, non-goals, anti-goals

**Goals**
- Mengajarkan sekitar 1.000 kanji (kumulatif N5–N2) beserta kosakatanya, dengan SRS (FSRS).
- Latihan bergaya soal JLPT: membaca kanji (漢字読み) dan memilih kanji yang benar (表記). (tahap 2)
- Kamus offline untuk mencari kanji kapan saja.
- Indikator kesiapan per level JLPT.

**Non-goals (versi ini)**
- Latihan menulis tangan / urutan coretan.
- Tata bahasa, listening, reading panjang.
- Login, server, sinkronisasi cloud, fitur sosial.
- iOS.

**Anti-goals (gagal walau secara teknis jalan)**
- Urutan level teracak. **N5 → N4 → N3 → N2 wajib berurutan.** Kanji level atas tidak boleh muncul di jalur belajar sebelum semua kanji level bawahnya diperkenalkan. (Pengecualian sadar: tombol "Tambahkan ke hafalan" di kamus.)
- Progres hilang karena update data atau reinstall tanpa peringatan.
- Arti/bacaan salah yang tidak bisa dikoreksi pengguna.
- Memakai konten berhak cipta (misalnya mnemonik WaniKani).
- Beban ulangan menumpuk sampai pengguna menyerah.

## 3. Batasan

- **Flutter, Android**, sepenuhnya **offline** (termasuk font, tidak ada unduhan saat runtime).
- Bahasa arti: **Indonesia**. Arti Inggris disimpan sebagai cadangan dan tampil kecil.
- Pengguna belum lancar kana: **toggle romaji**, default **menyala**. **[Claude]**
- Acuan level JLPT: **daftar Jonathan Waller (tanos.co.uk)**.
- Lingkungan pengembangan: Windows 11, Flutter dan Python 3.11 terpasang.

## 4. Pendekatan

### 4.1 Penyimpanan dan arsitektur

| | Pendekatan | Trade-off | Status |
|---|---|---|---|
| A | **Dua SQLite: `content.db` (dibundel, read-only) + `user.db` (progres)**, Flutter `drift`, data disiapkan script Python | Setup awal lebih banyak, tapi update konten tidak menimpa progres, dan pencarian cepat lewat FTS5 | **Dipilih** |
| B | JSON di assets + Hive | Cepat mulai, tapi kamus tidak punya pencarian teks cepat, dan konten serta editan pengguna mudah tercampur | Ditolak |
| C | Backend online (Firebase/Supabase) | Sinkron antar-HP, tapi butuh internet dan berlebihan untuk satu pengguna | Ditolak |

SRS: **FSRS** dipilih, bukan SM-2, karena jumlah ulangan lebih sedikit untuk tingkat ingatan yang sama. State management: **GetX** (controller + `Rx`/`Obx`, DI lewat `Get.put`/`Get.find`), dengan struktur clean architecture (`core` / `domain` / `data` / `presentation`). Awalnya Riverpod; diganti atas permintaan Rizky pada 2026-12-05. Navigasi tetap memakai `Navigator` karena `GetMaterialApp` belum cocok dengan `material_ui` di Flutter 3.50.

### 4.2 Terjemahan ke Indonesia

Tidak ada kamus Jepang–Indonesia terbuka (JMdict tidak punya arti bahasa Indonesia), jadi semua arti diterjemahkan dari bahasa Inggris oleh model AI.

| | Pendekatan | Trade-off | Status |
|---|---|---|---|
| A | **Claude menerjemahkan di sesi Claude Code**, per batch, hasil disimpan sebagai JSON di repo | Tanpa API key dan biaya, tapi manual dan butuh beberapa sesi | **Dipilih [Rizky]** |
| B | Script Python memanggil Claude API | Otomatis dan bisa diulang, tapi butuh API key dan biaya | Ditolak |

### 4.3 Ritme belajar kanji vs kosakata

Masalahnya: sekitar 1.000 kartu kanji dan kira-kira 6.800 kartu kosakata (±3.400 kata ber-kanji × 2 jenis kartu; angka perkiraan, dihitung pasti di pipeline). Kalau target 15–20 kanji/hari dipertahankan dan kosakata ikut terbuka secepat itu, kartu baru jadi sekitar 115 per hari, jauh di atas 60 menit.

| | Pendekatan | Trade-off | Status |
|---|---|---|---|
| A | Kanji cepat (15/hari), kosakata hanya sebagian | Kanji cepat "selesai", tapi soal JLPT menguji kata, jadi kesiapan ujian justru lambat | Ditolak |
| B | **Satu jatah kartu baru per hari untuk kanji + kosakata; kanji berhenti sementara kalau antrean kosakata panjang** | Kanji rata-rata hanya 3–5/hari, tapi kanji dan kata yang memakainya dipelajari berdekatan, dan beban harian stabil | **Dipilih [Rizky]** |

Perkiraan dengan jatah 25 kartu/hari (≈ 45 menit): N5 selesai diperkenalkan sekitar pertengahan Jan 2027, N4 akhir Feb 2027, N3 akhir Jun 2027, N2 sekitar Okt 2027. Dengan jadwal itu, JLPT Juli 2027 realistis untuk N4 (atau N3), dan Desember 2027 untuk N2. Semua angka perkiraan kasar.

## 5. Tahapan

**Tahap 1: belajar kanji** (dibangun dulu, langsung dipakai) **[Rizky menyetujui pembagian; isi pembagian: Claude]**
- Pipeline: kanji N5–N2 (KANJIDIC2 + tanos + KRADFILE), urutan belajar, kanji mirip, terjemahan arti kanji (~1.000).
- Aplikasi:
  - layar Hari ini;
  - sesi: ulangan, lalu kanji baru per 5;
  - halaman detail kanji;
  - kamus kanji;
  - progres per level;
  - pengaturan;
  - edit arti dan mnemonik;
  - backup/restore;
  - layar Tentang;
  - mode gelap.
- Ritme: **kanji baru per hari**, default 15, bisa diatur.

**Tahap 2: kosakata**
- Pipeline: kosakata tanos N5–N2 dan terjemahannya (~3.400 kata ber-kanji).
- Aplikasi:
  - kartu baca (漢字読み) dan tulis (表記) dengan pilihan ganda 4 opsi;
  - contoh kosakata di halaman kanji;
  - pencarian kosakata di kamus;
  - jatah gabungan (bagian 8.3);
  - pengingat notifikasi;
  - statistik harian (akurasi, streak).
- Saat tahap 2 dipasang, kanji sudah jauh di depan, jadi antrean kosakata panjang dan kanji baru otomatis berhenti sampai kosakata terkejar. Ini memang disengaja.

Pipeline dan skema dirancang untuk kedua tahap sejak awal, supaya tahap 2 cukup menambah, tidak membongkar.

## 6. Data dan pipeline (Python)

### 6.1 Sumber
- **KANJIDIC2** (EDRDG, CC BY-SA 4.0): arti Inggris, on'yomi, kun'yomi, jumlah coretan, frekuensi.
- **Daftar kanji JLPT tanos** (Jonathan Waller, CC BY): level N5–N2.
- **Daftar kosakata JLPT tanos** (CC BY): kosakata per level, bacaan, arti Inggris. (tahap 2)
- **KRADFILE** (EDRDG, CC BY-SA 4.0): komponen/radikal tiap kanji.
- Layar "Tentang" memuat atribusi semua sumber dan lisensi font.
- File sumber mentah disimpan di repo (atau diunduh oleh script ke folder yang di-ignore). Cara mendapatkan daftar tanos dalam format terbaca mesin ditentukan builder. Tanos menyediakan file per level, dan ada turunan terbuka di GitHub. Sumber yang dipakai wajib dicatat.

### 6.2 Aturan isi
- Kanji hanya yang ada di daftar tanos N5–N2. Kanji yang muncul di beberapa level memakai level terendah.
- **Bacaan yang ditampilkan dan diuji** **[Claude]**: KANJIDIC2 memuat semua bacaan, termasuk yang langka (生 punya lebih dari selusin), dan tidak punya penanda "bacaan umum".
  - Bacaan nama (`nanori`) dibuang.
  - Setiap bacaan on/kun diberi flag `utama` kalau bacaan itu muncul di kosakata tanos N5–N2 yang memakai kanji tersebut. Karena itu daftar kosakata tanos sudah diparse sejak tahap 1, walau belum diterjemahkan.
  - Kanji yang tidak punya bacaan berflag `utama` memakai on'yomi pertama dan kun'yomi pertama dari KANJIDIC2 sebagai bacaan utama.
  - Kartu, halaman pengenalan, dan hasil kamus hanya menampilkan bacaan utama. Halaman detail menampilkan bacaan lainnya dalam bagian "Bacaan lain" yang terlipat.
  - Pencarian kana/romaji mencakup semua bacaan, tapi hasil yang cocok lewat bacaan utama diurutkan lebih dulu.
- On'yomi ditulis katakana, kun'yomi hiragana (okurigana dipisah titik dari KANJIDIC, tampilan di aplikasi boleh lebih rapi). Romaji dibangkitkan otomatis (Hepburn, vokal panjang dengan makron: kyū).
- Contoh kosakata di kartu kanji **hanya dari level yang sama atau lebih rendah**. (tahap 2)
- Kosakata masuk jalur belajar hanya jika **semua kanji di dalamnya sudah diperkenalkan** dan **level JLPT kata itu sendiri ≤ level aktif** (level kanji yang sedang diperkenalkan). Contoh: 大事 (N3) baru terbuka setelah jalur kanji masuk N3, walau 大 dan 事 sudah dikenal sejak N5/N4. Tujuannya supaya urutan ujian bertahap juga berlaku untuk kosakata. **[Rizky]** Kosakata yang memuat kanji di luar daftar N5–N2 tidak masuk jalur belajar, tapi tetap bisa dicari di kamus. **[Claude]**
- Kosakata yang ditulis tanpa kanji (kana saja) tidak masuk aplikasi. **[Claude]**

### 6.3 Urutan belajar
- Antar-level terkunci: N5 → N4 → N3 → N2.
- Di dalam level: kanji yang menjadi komponen kanji lain di level yang sama didahulukan (木 sebelum 休). Setelah itu urut frekuensi KANJIDIC (yang tidak punya frekuensi di akhir), lalu jumlah coretan.
- Disimpan sebagai kolom `order` global (1..N) di `content.db`.

### 6.4 Kanji mirip **[Claude]**
- Untuk tiap kanji, dicari maksimal 3 kanji mirip dari daftar N5–N2: kanji yang berbagi komponen KRADFILE dengan jumlah coretan berdekatan (selisih ≤ 2), diurutkan dari yang paling banyak berbagi komponen. Builder boleh memakai dataset kemiripan terbuka kalau hasilnya lebih baik, asal lisensinya cocok.
- Dipakai di halaman kanji (peringatan "Mirip: ...") dan sebagai bahan pengecoh pilihan ganda di tahap 2.

### 6.5 Alur terjemahan
1. Pipeline menulis entri yang belum diterjemahkan ke `data/translations/todo/<jenis>_<nnn>.json`, sekitar 200 entri per file. Isinya ID, kanji/kata, bacaan, arti Inggris, dan level.
2. Claude menerjemahkan di sesi Claude Code, lalu menulis hasilnya ke `data/translations/id/<jenis>_<nnn>.json` dengan format `{id, meaning_id, perlu_cek}`.
3. Aturan terjemahan: 1–3 makna pendek dipisah koma, kosakata diterjemahkan sebagai kata utuh (大人 = "orang dewasa"), dan istilah dibuat konsisten lewat `data/translations/glossary.md`.
4. Entri yang ragu diberi `perlu_cek: true`.
5. Pipeline menggabungkan hasilnya ke `content.db`. Entri yang belum diterjemahkan tetap masuk dengan `meaning_id` kosong, dan aplikasi menampilkan arti Inggris.

### 6.6 Keluaran
- `content.db` dengan nomor versi konten (`meta.content_version`, naik setiap build).
- Laporan pipeline: jumlah kanji/kata per level, entri tanpa terjemahan, entri `perlu_cek`, dan pelanggaran aturan (lihat 6.7).
- Subset font (bagian 10.3).

### 6.7 Pemeriksaan wajib di pipeline (gagal = build gagal)
- Setiap kanji punya level, `order` unik, minimal satu arti Inggris, dan minimal satu bacaan.
- Urutan level tidak pernah mundur sepanjang `order`.
- Semua kanji di tanos N5–N2 ada di keluaran (atau tercatat di laporan beserta alasannya).
- (tahap 2) Setiap contoh kosakata di kartu kanji punya level ≤ level kanji. Setiap kata di jalur belajar hanya berisi kanji N5–N2. ID kosakata unik.

## 7. Penyimpanan di HP

### 7.1 `content.db` (read-only, dibundel)
- Berisi kanji, (tahap 2) kosakata, arti ID/EN, bacaan, romaji, komponen, kanji mirip, level, `order`, flag `perlu_cek`, dan indeks FTS5 untuk pencarian.
- Saat aplikasi dibuka: kalau `content_version` di asset lebih baru dari salinan di penyimpanan aplikasi, salinannya diganti. `user.db` tidak pernah disentuh oleh proses ini.
- Dibuka bersama `user.db` lewat `ATTACH` supaya bisa di-join.

### 7.2 `user.db` (progres)
- Isinya:
  - state FSRS per kartu;
  - log review (rating, waktu, durasi);
  - mnemonik pengguna;
  - override arti dan override bacaan utama (kanji; tahap 2 juga kosakata);
  - daftar "tambahkan ke hafalan";
  - pengaturan;
  - versi skema;
  - waktu backup terakhir.
- Merujuk konten lewat **ID stabil**. Kanji memakai karakternya sendiri. Kosakata memakai `"<tulisan>|<bacaan kana>"`, misalnya `大人|おとな`. **[Claude]**
- Kalau update konten menghapus sebuah ID, data progresnya tidak dihapus, hanya disembunyikan. **[Claude]**
- Override bacaan hanya mengubah tampilan, pencarian, dan (tahap 2) jawaban benar di pilihan ganda. ID tidak pernah berubah karena override, jadi ID kosakata tetap memakai bacaan asli dari pipeline. **[Claude]**
- Migrasi skema `user.db` memakai mekanisme migrasi `drift` dan wajib diuji.

### 7.3 Backup/restore
- **Ekspor**: `user.db` disalin dalam keadaan konsisten (misalnya `VACUUM INTO`) ke file `kanji-backup-YYYYMMDD.db`, lalu disimpan lewat dialog simpan/bagikan Android.
- **Impor**: file divalidasi dulu (skema dan versi), lalu muncul konfirmasi "Progres di HP ini akan diganti", baru diganti. Sebelum diganti, `user.db` lama disalin otomatis sebagai cadangan.
- Kalau backup terakhir lebih dari 14 hari, layar Hari ini menampilkan pengingat kecil. **[Claude]**

## 8. SRS dan sesi belajar

### 8.1 FSRS
- Paket Dart port resmi dari tim open-spaced-repetition. Builder memastikan versi, parameter default, dan dukungan learning steps.
- Target retensi default 0,9. **[Claude]**
- "Dikuasai" = stabilitas FSRS ≥ 21 hari. **[Claude]**

### 8.2 Jenis kartu
1. **Kanji (tahap 1)**: tampil kanji, lalu pengguna mengingat arti dan minimal satu bacaan. Setelah jawaban dibuka, pengguna menilai sendiri: **Lupa / Sulit / Ingat / Mudah** (= Again/Hard/Good/Easy), dengan perkiraan interval di bawah tiap tombol.
2. **Kosakata – baca (tahap 2)**: tampil kata ber-kanji, pilih bacaan yang benar dari 4 opsi.
3. **Kosakata – tulis (tahap 2)**: tampil kana, pilih tulisan kanji yang benar dari 4 opsi. Kartu ini baru terbuka setelah kartu baca kata yang sama punya stabilitas ≥ 7 hari. **[Claude]**
- Pilihan ganda dinilai otomatis: benar = Ingat, salah = Lupa.
- Pengecoh untuk kartu baca: bacaan kata lain yang mirip (panjang dan bunyi berdekatan, atau salah panjang vokal/dakuten). Untuk kartu tulis: kata dengan kanji mirip (6.4) atau kanji homofon. Strategi detail diserahkan ke builder tahap 2.

### 8.3 Ritme harian
**Tahap 1**
- Kanji baru per hari: default 15, bisa diatur.

**Tahap 2** **[Rizky]**
- Satu pengaturan: **kartu baru per hari**, default 25, ditampilkan bersama perkiraan waktu ("≈ 45 menit").
- Jatah diisi berurutan:
  1. kartu baca kosakata yang sudah terbuka (memenuhi kedua syarat di 6.2), urut level lalu `order` kata;
  2. kartu tulis yang sudah memenuhi syarat;
  3. kanji baru, **hanya kalau antrean kosakata yang terbuka tapi belum dipelajari < 30 kata**.
- Kanji yang ditambahkan dari kamus ("Tambahkan ke hafalan") didahulukan di antara kanji baru dan tetap memakai jatah.

**Rem ulangan (kedua tahap)** **[Claude]**
- Batas default 200 ulangan jatuh tempo, bisa diatur atau dimatikan.
- Kalau ulangan jatuh tempo melewati batas, kartu baru hari itu dipotong setengah. Kalau melewati 1,5× batas, kartu baru hari itu 0.

**Perkiraan waktu**
- Dihitung dari durasi rata-rata di log review. Sebelum ada data cukup, dipakai 8 detik per ulangan dan 45 detik per kartu baru.

### 8.4 Alur sesi
1. **Ulangan jatuh tempo dulu**, diacak. Kartu yang dinilai Lupa muncul lagi di sesi yang sama sesuai learning steps FSRS.
2. **Kanji baru per kelompok 5**:
   - tampilkan 5 halaman pengenalan;
   - setelah itu kelima kanji langsung dites sebagai kartu kanji dengan urutan acak;
   - penilaian pertama menjadi review pertama FSRS;
   - kanji yang Lupa diulang di akhir kelompok;
   - lanjut ke kelompok berikutnya sampai jatah habis.
3. **Ringkasan**: jumlah ulangan dan kanji baru hari ini, lalu kembali ke Hari ini.
- Sesi boleh berhenti di tengah. Progres tiap kartu tersimpan saat dinilai, dan kanji baru yang sudah diperkenalkan tapi belum dites dilanjutkan di sesi berikutnya. **[Claude]**

## 9. Layar dan navigasi

Navigasi bawah, 3 tab. Ikonnya kanji, bukan ikon biasa: **学 Belajar · 辞 Kamus · 進 Progres**. **[Rizky menyetujui mockup]**

- **学 Belajar / Hari ini**:
  - tanggal;
  - ulangan jatuh tempo (angka besar sebagai fokus layar);
  - jumlah kanji baru dan perkiraan waktu;
  - progres level aktif (diperkenalkan/total), level berikutnya tampil "terkunci";
  - satu tombol **Mulai sesi**;
  - "Pengaturan" di pojok kanan atas.
  - Keadaan kosong: "Tidak ada ulangan. Sampai besok." Kalau jatah sudah habis, tombol berubah jadi "Belajar lagi besok" (nonaktif), dengan opsi "Tambah 5 kanji".
- **Sesi**:
  - progres "12 / 34" dan bar tipis;
  - kotak 原稿用紙 berisi kanji;
  - tombol **Tampilkan jawaban**;
  - setelah dibuka: arti ID (besar), arti EN (kecil), ON/KUN beserta romaji, bagian/komponen, lalu 4 tombol penilaian.
  - Tombol kembali menampilkan konfirmasi "Akhiri sesi?".
- **Pengenalan kanji baru**:
  - "Kanji baru 3 / 5";
  - kotak kanji, arti, ON/KUN, bagian, "Mirip: ...";
  - kolom mnemonik (opsional);
  - tombol **Berikutnya**.
  - Entri `perlu_cek` diberi tanda kecil "arti belum dicek".
- **Detail kanji** (dari kamus, progres, atau ketuk kanji di sesi):
  - semua info kanji;
  - huruf Mincho besar, dan contoh kecil huruf gaya buku pelajaran (教科書体) sebagai pembanding bentuk tulisan tangan **[Claude]**;
  - status SRS (belum dipelajari / sedang dipelajari / dikuasai, jadwal berikutnya);
  - edit arti dan bacaan utama (override, ada tanda "diedit" dan tombol kembalikan);
  - "Bacaan lain" (terlipat);
  - mnemonik;
  - tombol **Tambahkan ke hafalan** kalau belum dipelajari;
  - (tahap 2) contoh kosakata.
- **辞 Kamus**:
  - satu kolom pencarian: kanji, kana, romaji, arti ID, arti EN, dan override arti pengguna;
  - hasil: kanji, arti, bacaan, label level, status;
  - keadaan kosong (sebelum mengetik): petunjuk cara mencari;
  - tidak ada hasil: "Tidak ditemukan" dan saran mencoba romaji atau arti Inggris.
- **進 Progres**:
  - per level: diperkenalkan / dikuasai / total;
  - jumlah ulangan hari ini;
  - (tahap 2) akurasi, streak, grafik harian.
- **Pengaturan**:
  - kanji baru per hari (tahap 2: kartu baru per hari);
  - romaji;
  - batas rem ulangan;
  - tema (ikut sistem / terang / gelap);
  - (tahap 2) jam pengingat;
  - backup dan restore;
  - Tentang.
- **Tentang**: atribusi sumber data dan lisensi font.

Mockup acuan ada di `.superpowers/brainstorm/` (file `arah-visual-v2.html` dan `alur-layar.html`).

## 10. Gaya visual **[Rizky]**

### 10.1 Arah
"Kertas & tinta": latar kertas krem, tinta hitam, satu aksen merah cap (朱). Kanji ditaruh di kotak bergaris ala kertas latihan 原稿用紙, dengan garis tepi dan garis tengah putus-putus berwarna merah pudar. Kanji memakai huruf **Mincho**, karena bentuknya sama dengan kertas soal JLPT.

Design Read: alat belajar harian untuk satu orang dewasa yang menyiapkan ujian, gaya cetakan kertas Jepang yang tenang, dial **ENERGY 1 / RHYTHM 1 / MOTION 1**. Gerak hanya transisi pendek (buka jawaban, pindah kartu, sekitar 150–200 ms) dan dimatikan kalau pengaturan "kurangi animasi" sistem aktif.

Motif identitas: kotak 原稿用紙 dan ikon tab berupa kanji. Aksen merah cap hanya dipakai di tombol **Lupa**, penanda tab aktif, dan garis kotak kanji. Tidak dipakai di tempat lain.

### 10.2 Warna (terang)

| Token | Nilai | Pakai |
|---|---|---|
| background | `#F4EFE4` | latar |
| ink | `#1E1B16` | teks utama, tombol utama |
| muted | `#5C554A` | teks sekunder |
| line | `#E2DACA` | pemisah, track progres |
| border | `#BFB4A0` | garis tombol sekunder dan input |
| shu | `#A8321F` | aksen (lihat 10.1) |
| genko | `#C4877A` / `#DDB2A8` | garis tepi / garis bantu kotak kanji |

Mode gelap memakai karakter yang sama (kertas gelap, tinta terang, merah cap yang lebih terang). Nilai warnanya ditentukan builder, dengan syarat semua teks lolos kontras WCAG AA (4,5:1, atau 3:1 untuk teks besar) di kedua mode. Ikut tema sistem secara default.

### 10.3 Huruf
- Kanji dan kana: **Noto Serif JP** (OFL), di-*subset* oleh pipeline hanya untuk karakter yang dipakai (kanji N5–N2, kana, tanda baca) supaya APK kecil. Dibundel, tidak diunduh.
- Huruf pembanding di detail kanji: **Klee One** (OFL, gaya buku pelajaran), juga di-subset.
- Teks Latin: **Literata** (OFL), serif yang mudah dibaca dan serasi dengan Mincho.

### 10.4 Aturan UI (antislop mode DURING aktif)
- Target sentuh minimal 48 dp. Semua tombol punya label aksesibel.
- Tidak ada angka atau klaim palsu di UI. Setiap layar data punya keadaan kosong, memuat, dan galat.
- Tidak ada tanda pisah panjang (em dash) di teks UI.
- Sebelum UI diserahkan, gate antislop dijalankan dan laporannya disertakan.

## 11. Keputusan Claude (ringkasan, bisa dikoreksi)

- Romaji default menyala.
- Bacaan utama = bacaan yang dipakai di kosakata tanos N5–N2. Bacaan nama dibuang, bacaan lain dilipat di halaman detail.
- Arti dan bacaan utama sama-sama bisa dikoreksi pengguna (override). ID tidak berubah.
- ID kosakata `"<tulisan>|<bacaan>"`. Progres untuk ID yang hilang disembunyikan, tidak dihapus.
- Kosakata kana saja dibuang. Kosakata dengan kanji di luar N5–N2 tidak masuk jalur belajar.
- Kanji mirip dihitung dari komponen KRADFILE + jumlah coretan, maksimal 3.
- Target retensi FSRS 0,9. Dikuasai = stabilitas ≥ 21 hari.
- Kartu tulis terbuka setelah kartu baca stabil ≥ 7 hari.
- Rem: lewat batas = kartu baru dipotong setengah, lewat 1,5× = 0.
- Kanji baru dikenalkan per 5, langsung dites.
- Pengingat backup setelah 14 hari.
- Contoh huruf gaya buku pelajaran di detail kanji.
- Pembagian isi tahap 1 dan tahap 2.

## 12. Diserahkan ke builder

Cara pengerjaan **[Rizky]**: dikerjakan oleh **satu agent** yang berganti peran (perencana, pembuat, penguji, peninjau), bukan banyak subagent paralel, supaya hemat token.

- Struktur folder repo (saran: `pipeline/` untuk Python, `app/` untuk Flutter, `data/` untuk sumber dan terjemahan).
- Skema tabel lengkap `content.db` dan `user.db`, dengan mengikuti aturan di bagian 6–8.
- Cara mendapatkan daftar tanos dalam format terbaca mesin.
- Versi paket FSRS dan learning steps.
- Detail strategi pengecoh (tahap 2).
- Nilai warna mode gelap.
- Pengujian:
  - pipeline: pemeriksaan di 6.7 sebagai test;
  - aplikasi: unit test untuk penjadwal sesi, ritme harian, rem, dan migrasi `user.db`;
  - widget test untuk alur sesi.
