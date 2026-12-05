# Desain: Aplikasi Belajar Kanji N5–N2 (nama sementara)

> **Digantikan** oleh `docs/superpowers/specs/2026-12-05-kanji-app-design.md`. Dokumen ini disimpan sebagai catatan brainstorming awal.

Tanggal: 2026-12-04
Status: gambaran besar, alur program detail akan di-brainstorm lanjut di Claude Code

---

## 1. Tujuan dan alasan

- Pemilik (dan satu-satunya pengguna): Rizky.
- Alasan: ingin kerja di Jepang, butuh sertifikat **JLPT N2**. Rencana ujian bertahap (N5/N4/N3 boleh diambil dulu) sampai N2.
- Kondisi sekarang: belajar mandiri, masih tahap hiragana/katakana lewat Duolingo. Masalah utama: tidak ada kamus untuk mengecek kanji, dan belum ada cara terstruktur belajar kanji.
- Aplikasi ini fokus ke **kanji + kosakata ber-kanji**. Tata bahasa, membaca panjang, dan mendengarkan dipelajari dari sumber lain.

## 2. Goals, non-goals, anti-goals

**Goals**
- Mengajarkan sekitar 1.000 kanji (kumulatif N5–N2) beserta kosakatanya, dengan SRS.
- Latihan bergaya soal JLPT: membaca kanji (漢字読み) dan memilih kanji yang benar (表記).
- Kamus offline untuk cari kanji kapan saja.
- Indikator kesiapan per level JLPT.

**Non-goals (versi pertama)**
- Latihan menulis tangan / urutan coretan (JLPT tidak menguji ini; kandidat fitur nanti).
- Tata bahasa, listening, reading panjang.
- Login, server, sinkronisasi cloud, fitur sosial.
- iOS (Android dulu; Flutter memungkinkan menyusul).

**Anti-goals (dianggap gagal walau secara teknis jalan)**
- Urutan level teracak. **N5 → N4 → N3 → N2 wajib berurutan.** Kanji level atas tidak boleh muncul di jalur belajar sebelum level bawahnya selesai diperkenalkan.
- Progres hilang karena update data atau reinstall tanpa peringatan.
- Arti/bacaan salah yang tidak bisa dikoreksi pengguna.
- Memakai konten berhak cipta (misalnya mnemonik WaniKani).
- Beban ulangan menumpuk sampai pengguna menyerah.

## 3. Batasan

- Platform: **Flutter, Android**, sepenuhnya **offline**.
- Bahasa arti: **Indonesia** (arti Inggris disimpan sebagai cadangan, tampil kecil).
- Pengguna belum lancar kana: perlu **toggle romaji** yang bisa dimatikan.
- Target belajar agresif: **15–20 kanji baru per hari** (bisa diatur).
- Level JLPT tidak punya daftar resmi sejak 2010; acuan yang dipakai adalah **daftar Jonathan Waller (tanos.co.uk)**, standar de facto komunitas.

## 4. Pendekatan yang dipertimbangkan

| | Pendekatan | Trade-off | Status |
|---|---|---|---|
| A | **Dua SQLite: DB konten (dibundel, read-only) + DB progres pengguna**, Flutter `drift`, data disiapkan script Python | Setup awal lebih banyak, tapi update konten tidak menimpa progres; pencarian cepat lewat FTS5 | **Dipilih** |
| B | JSON di assets + Hive | Cepat mulai, tapi pencarian kamus harus manual dan konten/editan pengguna mudah tercampur | Ditolak |
| C | Backend online (Firebase/Supabase) | Sinkron antar-HP, tapi butuh internet dan berlebihan untuk aplikasi pribadi | Ditolak |

**SRS:** SM-2 (klasik, sederhana) vs **FSRS** (lebih baru, tersedia di Anki, jumlah ulangan lebih sedikit untuk tingkat ingatan yang sama). **Dipilih FSRS**, karena target 15–20 kanji/hari membuat beban ulangan jadi faktor utama.

**State management:** Riverpod (keputusan builder, boleh diganti).

> Catatan: pilihan A + FSRS + Riverpod adalah rekomendasi Claude yang diterima Rizky saat brainstorming awal; masih boleh dikoreksi saat brainstorming lanjutan.

## 5. Arsitektur besar

```
[Laptop] Script Python (pipeline data)
   KANJIDIC2 + daftar JLPT tanos + kosakata tanos + KRADFILE
   → gabung, filter N5–N2, urutkan, terjemahkan ke Indonesia
   → content.db (SQLite)  ──dibundel ke APK──┐
                                             ▼
[HP] Aplikasi Flutter
   content.db (read-only)      user.db (progres)
   - kanji, kosakata, arti     - status SRS per kartu (FSRS)
   - radikal, urutan, level    - mnemonik pengguna
   - indeks pencarian (FTS5)   - override arti pengguna
                               - pengaturan, riwayat review
```

- `content.db` boleh diganti versi baru kapan saja (perbaikan data). `user.db` merujuk konten lewat ID stabil (kanji: karakternya; kosakata: ID dari pipeline), jadi progres tetap utuh.
- Backup/restore: ekspor `user.db` ke file, impor kembali di HP lain.

## 6. Data

**Sumber**
- **KANJIDIC2** (EDRDG): arti Inggris, on'yomi, kun'yomi, jumlah coretan, frekuensi.
- **Daftar kanji JLPT tanos** (Jonathan Waller, CC BY): level N5–N2.
- **Daftar kosakata JLPT tanos** (CC BY): kosakata per level, bacaan, arti Inggris.
- **KRADFILE** (EDRDG): pecahan komponen/radikal tiap kanji.
- Lisensi EDRDG (CC BY-SA) dan tanos (CC BY) mewajibkan atribusi → layar "Tentang" berisi kredit sumber.

**Aturan isi**
- Contoh kosakata pada kartu kanji **hanya dari level yang sama atau lebih rendah**.
- Kosakata baru masuk jalur belajar hanya jika **semua kanji di dalamnya sudah diperkenalkan**.
- On'yomi ditulis katakana, kun'yomi hiragana; romaji dibangkitkan otomatis (Hepburn).

**Urutan belajar**
- Antar-level: terkunci N5 → N4 → N3 → N2.
- Di dalam level: kanji yang menjadi komponen kanji lain didahulukan (mis. 木 sebelum 休), lalu kanji yang lebih sering muncul.
- Urutan dihitung di pipeline dan disimpan sebagai kolom `order` di `content.db`, bukan dihitung di HP.

**Terjemahan ke Indonesia**
- Dilakukan sekali di pipeline, per batch, dengan konteks (kosakata diterjemahkan sebagai kata utuh, mis. 大人 = "orang dewasa").
- Arti Inggris tetap disimpan (`meaning_en`).
- Entri yang ambigu ditandai di pipeline untuk dicek manual.
- Pengguna bisa mengedit arti di aplikasi; editan disimpan di `user.db` sebagai override, tidak mengubah `content.db`.

## 7. Fitur

**A. Belajar (jalur SRS)**
- Sesi harian: kartu baru (sesuai target) + ulangan yang jatuh tempo.
- Jenis kartu:
  1. **Kanji**: tampil kanji → ingat arti + bacaan utama (pengenalan).
  2. **Kosakata – baca**: tampil kata ber-kanji → pilih bacaan yang benar (gaya 漢字読み).
  3. **Kosakata – tulis**: tampil kana → pilih kanji yang benar (gaya 表記).
- Format pilihan ganda (4 opsi) untuk jenis 2 dan 3; pengecoh diambil dari bacaan/kanji yang mirip.
- Setiap kartu punya halaman detail: arti (ID + EN kecil), on/kun, radikal, contoh kosakata, mnemonik pengguna.

**B. Kamus**
- Cari lewat kanji, kana, romaji, atau arti Indonesia/Inggris.
- Mencakup semua kanji di `content.db`, termasuk yang belum dipelajari.
- Tombol "tambahkan ke hafalan" untuk mempelajari kanji lebih awal di luar urutan (pengecualian sadar dari pengguna, bukan pengacakan otomatis).

**C. Pengaturan beban**
- Target kanji baru per hari: bisa diatur (default 15).
- Estimasi waktu harian ditampilkan ("20 baru + 140 ulangan ≈ 50 menit").
- **Rem otomatis:** jika tumpukan ulangan melewati batas (default 200), kartu baru dikurangi sementara. Batas bisa diatur/dimatikan.

**D. Progres**
- Per level: jumlah kanji diperkenalkan / dikuasai / total.
- "Dikuasai" = kartu dengan interval/stabilitas FSRS ≥ 21 hari (keputusan Claude, bisa diubah).
- Statistik harian (jumlah review, akurasi, streak).

**E. Lainnya**
- Pengingat harian lewat notifikasi lokal (jam bisa diatur).
- Toggle romaji.
- Backup/restore `user.db`.
- Layar "Tentang" dengan atribusi data.

## 8. Keputusan Claude (bisa dikoreksi)

- Level berikutnya mulai memberi kartu baru setelah **semua kanji level sekarang sudah diperkenalkan** (bukan menunggu semua dikuasai). Kesiapan ujian dilihat dari indikator "dikuasai".
- Kartu kanji memakai self-grading (Again/Hard/Good/Easy seperti Anki); kartu kosakata pilihan ganda dinilai otomatis (benar = Good, salah = Again).
- Default target 15/hari, batas rem 200 ulangan.

## 9. Diserahkan ke builder / brainstorming lanjutan

- Alur layar dan navigasi detail.
- Skema tabel lengkap `content.db` dan `user.db`.
- Package FSRS untuk Dart dan parameter awalnya.
- Strategi pengecoh pilihan ganda.
- Desain UI.
- Struktur script pipeline Python dan proses verifikasi terjemahan.
