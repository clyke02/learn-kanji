# Desain: Tahap 3 bagian 5, ujian per level

Tanggal: 2026-12-18
Status: dikerjakan tanpa sesi tanya-jawab. Rizky melanjutkan pola bagian 3 dan 4 ("saya cek diakhir aja"), dan semua keputusan **[Claude]** diperiksa di akhir.
Melanjutkan: `2026-12-05-kanji-app-design.md` dan rancangan tahap 3 bagian 1, 3, dan 4.

Penanda: **[Rizky]** = diputuskan Rizky. **[Claude]** = keputusan Claude, boleh dikoreksi.

---

## 1. Tujuan

Keputusan Rizky di rancangan bagian 1 (tabel bagian tahap 3, baris 5):
- Ujian per level, gaya JLPT, sepenuhnya bahasa Jepang: 漢字読み, 表記, lalu 文脈規定 kalau pengecohnya bisa dijamin. **[Rizky]**
- Lulus sekitar 70%. **[Rizky]**
- Kalau gagal: kanji dan kata yang salah dijadwalkan ulang di FSRS, kartu baru level berikutnya dikunci, dan ujian bisa diulang setelah kartu-kartu itu diulang. **[Rizky]**

Tujuannya, Rizky bisa memastikan sendiri bahwa satu level benar-benar dikuasai sebelum naik, dengan bentuk soal yang mirip ujian JLPT yang akan ia ambil.

**Bukan bagian ini**
- 文脈規定 (isian kalimat). Pengecoh dari pipeline hanya dijamin salah untuk bacaan dan tulisan. Untuk isian, kata lain yang dipilih sebagai pengecoh bisa saja cocok di kalimat itu, dan memastikannya butuh penilaian makna per kalimat. Syarat Rizky ("kalau pengecohnya bisa dijamin") tidak terpenuhi, jadi jenis soal ini ditunda. Data letak kata di kalimat (bagian 4) tetap siap. **[Claude]**
- Ujian N1. Kosakata N1 belum masuk jalur belajar (bagian 2), jadi soal N1 belum bisa dibuat. Ujian N1 muncul sendiri setelah bagian 2, tanpa perubahan kode, karena syaratnya sama. **[Claude]**
- Batas waktu, skor per bagian, dan riwayat semua percobaan di layar. **[Claude]**
- Soal tata bahasa dan mendengar.

**Gagal walaupun jalan secara teknis**
- Pengecoh yang ternyata juga jawaban sah (soal tidak adil).
- Jalur belajar macet: kartu baru terkunci tapi ujian tidak bisa diulang, atau ujian tidak pernah terbuka.
- Jawaban salah tidak mengubah jadwal kartu, sehingga ujian ulang terbuka tanpa latihan.
- Kegagalan ujian menghapus atau merusak data kartu.

## 2. Kapan ujian terbuka [Claude]

Ujian level N (N5 sampai N1) **terbuka** kalau dua hal terpenuhi:
1. Semua kanji level N sudah punya kartu (sudah diperkenalkan).
2. Ada minimal 20 kata soal: kata jalur belajar level N yang sudah punya kartu `baca:` dan tulisannya memuat kanji.

Ujian tidak menunggu semua kosakata level N diperkenalkan. Sebagian kata N5 memuat kanji N4, dan kata itu baru terbuka setelah kanji N4 diperkenalkan. Kalau ujian menunggu kata-kata itu, padahal kegagalan mengunci kanji N4, jalur bisa macet.

Ujian yang terbuka boleh diambil kapan saja dan diulang sebagai latihan, juga setelah lulus. Pengecualiannya ada di 4.3.

## 3. Isi ujian

### 3.1 Susunan [Claude]
- 20 soal: 10 soal 漢字読み lalu 10 soal 表記, seperti 問題1 dan 問題2 di JLPT.
- Kata soal diambil acak dari kata soal level N (lihat bagian 2). Satu kata hanya muncul sekali per ujian. Kalau pengecoh suatu kata kurang dari 3 untuk jenis soalnya, kata itu diganti kata lain.
- **漢字読み:** kata berkanji digarisbawahi; pilih bacaannya. Opsinya bacaan benar dan 3 pengecoh `baca` dari pipeline.
- **表記:** bacaan kata (hiragana) digarisbawahi; pilih tulisan kanjinya. Opsinya tulisan benar dan 3 pengecoh `tulis` dari pipeline.
- Jawaban benar memakai bacaan dan tulisan yang tampil di app, termasuk hasil edit pengguna, seperti soal pilihan ganda di sesi (`buildQuestion`). Pengecoh yang sama dengan jawaban benar dibuang.
- Pengecoh pipeline sudah mengecualikan bacaan dan tulisan lain yang sah untuk kata itu, termasuk dari JMdict. Itulah jaminan keadilan soal.

### 3.2 Konteks kalimat [Claude]
Soal memakai kalimat contoh dari bagian 4 kalau bentuk yang ditandai di kalimat sama persis dengan tulisan kata (misalnya 学校, bukan 休んだ untuk 休む). Kalimat yang dipakai adalah kalimat dengan peringkat tertinggi yang memenuhi syarat. Untuk 表記, kalimat juga tidak boleh memuat tulisan kata itu di tempat lain, karena akan membocorkan jawaban. Di data asli, sekitar 70% kata soal punya kalimat seperti ini.
- **漢字読み:** kalimat tampil apa adanya, dan kata itu digarisbawahi.
- **表記:** kata di kalimat diganti bacaannya (hiragana), lalu digarisbawahi.
- Tanpa kalimat yang memenuhi syarat, hanya kata itu (atau bacaannya) yang tampil, digarisbawahi.
- Terjemahan kalimat dan arti kata tidak ditampilkan, karena ujiannya sepenuhnya bahasa Jepang.

### 3.3 Perintah soal (bahasa Jepang) [Claude]
Ikuti gaya JLPT per level:

| Level | 漢字読み | 表記 |
|---|---|---|
| N5, N4 | もんだい1 · ＿＿の ことばは ひらがなで どう かきますか。 | もんだい2 · ＿＿の ことばは どう かきますか。 |
| N3 sampai N1 | 問題1 · ＿＿の言葉の読み方として最もよいものを一つ選びなさい。 | 問題2 · ＿＿の言葉を漢字で書くとき、最もよいものを一つ選びなさい。 |

Label (もんだい1, 問題2, dan seterusnya) tampil di baris sendiri di atas perintah; tanda · di tabel hanya pemisah. Karakter ＿ ditambahkan ke karakter tambahan subset font (`EXTRA_CHARS` di `fonts.py`). Semua kanji di perintah ini termasuk kanji jalur, jadi sudah ada di subset.

### 3.4 Cara menjawab [Claude]
- Ketuk opsi = jawab, lalu langsung pindah ke soal berikutnya. Tidak ada tanda benar atau salah selama ujian. Pola ketuk-untuk-menjawab sama dengan soal pilihan ganda di sesi.
- Romaji tidak ditampilkan, walaupun pengaturan romaji menyala.
- Header menampilkan "Ujian N5" dan nomor soal (mis. "7 / 20"), dengan tombol tutup.
- Keluar di tengah ujian meminta konfirmasi ("Keluar dari ujian? Jawabanmu tidak disimpan."). Ujian yang tidak selesai tidak dicatat dan tidak mengubah kartu.

## 4. Hasil

### 4.1 Nilai [Claude]
Lulus kalau benar ≥ 70% (14 dari 20).

### 4.2 Kalau ada jawaban salah
Setiap jawaban salah menjadwalkan ulang kartu terkait dengan penilaian **Lupa** di FSRS, seperti tombol Lupa di sesi. **[Rizky]** Kartunya **[Claude]**:
- 漢字読み salah: kartu `baca:` kata itu.
- 表記 salah: kartu `tulis:` kata itu kalau sudah ada, kalau belum kartu `baca:`. Ditambah kartu `kanji:` untuk setiap kanji di tulisan yang benar yang berbeda dari opsi yang dipilih pada posisi yang sama, kalau panjang keduanya sama dan kanji itu punya kartu. Contoh: jawaban 休日, dipilih 体日, maka kartu 休 ikut dijadwalkan ulang.
- Satu kartu dijadwalkan ulang sekali saja per ujian, walaupun salah di beberapa soal.
- Penjadwalan ulang dicatat di log review (penilaian Lupa, durasi = waktu menjawab soal itu). Jadi penilaian ini ikut dihitung di statistik akurasi dan jumlah review harian.
- Jawaban benar tidak mengubah jadwal kartu. Ujian adalah pemeriksaan, bukan sesi ulangan.

Penjadwalan ulang berlaku saat lulus maupun gagal: kata yang salah tetap perlu diulang. **[Claude]**

Percobaan dan penjadwalan ulang disimpan dalam satu transaksi. Kalau gagal disimpan, tidak ada yang berubah.

### 4.3 Kalau gagal [Rizky]
- **Kunci kartu baru:** selama percobaan terakhir ujian level N gagal, kartu baru yang levelnya lebih sulit dari N tidak diberikan. Ini mencakup kanji jalur (level N−1 sampai 1), kartu `baca:` kosakata jalur level N−1 sampai 1, dan kartu `tulis:` kata level itu. **[Claude]** Kalau beberapa level gagal, yang berlaku adalah yang paling mudah (angka N terbesar).
- Tetap jalan **[Claude]**:
  - ulangan jatuh tempo;
  - kartu baru level N dan yang lebih mudah;
  - kanji dari antrean prioritas ("Tambahkan ke hafalan"), karena itu pilihan sengaja pengguna;
  - pengenalan yang sudah dilihat tapi belum dites.
- **Ulang ujian:** ujian level N terbuka lagi setelah setiap kartu yang dijadwalkan ulang oleh percobaan gagal itu sudah dinilai lagi di sesi (ada log review setelah waktu ujian). Nilainya bebas. Kalau sebuah kartu ternyata sudah tidak ada, kartu itu tidak ditunggu. **[Claude]**
- Lulus ujian ulang membuka kunci. **[Claude]**

Mengulang ujian yang sudah lulus lalu gagal akan mengunci lagi, karena yang dihitung adalah percobaan terakhir. **[Claude]**

### 4.4 Layar hasil [Claude]
- Hasil besar dalam bahasa Jepang: **合格** atau **不合格**, dengan nilai "15 / 20 benar (75%)".
- Kalau gagal: "Kartu baru N4 dikunci sampai ujian N5 lulus. Ulangi kartu yang salah di sesi, lalu ujian bisa diulang."
- Kalau ada jawaban salah: "Jawaban salah" dengan daftar per soal: tulisan kata, bacaan, pilihanmu (dicoret), dan jawaban benar. Tidak ada terjemahan.
- Tombol "Selesai" kembali ke beranda.

## 5. Di aplikasi

### 5.1 Beranda [Claude]
Satu blok ujian di bawah status level, hanya kalau ada yang perlu ditampilkan. Prioritasnya:
1. **Gagal, menunggu ulangan:** "Ujian N5 belum lulus (12 / 20). Kartu baru N4 dikunci. Ulangi 6 kartu lagi di sesi, lalu ujian bisa diulang." Tidak ada tombol ujian. Angka adalah jumlah kartu yang belum dinilai lagi.
2. **Gagal, siap diulang:** "Ujian N5 belum lulus. Kartu yang salah sudah diulang." dan tombol "Ulangi ujian N5".
3. **Terbuka, belum pernah lulus:** "Semua kanji N5 sudah diperkenalkan. 20 soal bacaan dan tulisan, lulus 70%." dan tombol "Mulai ujian N5". Kalau beberapa level terbuka, yang ditampilkan adalah level termudah yang belum lulus.

Kalau beberapa level gagal, yang ditampilkan adalah level yang mengunci (4.3). Tombol ujian memakai `OutlinedButton`, karena tombol utama beranda tetap "Mulai sesi".

### 5.2 Progres [Claude]
Di bawah baris Kosakata setiap level yang pernah diuji: "Ujian: lulus 17 / 20" atau "Ujian: belum lulus 12 / 20" (percobaan terakhir). Kalau ujian terbuka, ada tombol teks "Mulai ujian N5" (atau "Ulangi ujian N5"). Dengan begitu, ujian level yang sudah lulus bisa diambil lagi sebagai latihan.

### 5.3 Data pengguna [Claude]
- Tabel baru `exam_attempts` di `user.db` (versi skema 3):
  - `id`, `level`, `taken_at`, `correct`, `total`, `passed`;
  - `lapsed_cards`: ID kartu yang dijadwalkan ulang, dipisah baris baru.
- Migrasi dari versi 2 hanya membuat tabel itu. Backup ikut membawanya karena backup menyalin seluruh `user.db`. Backup versi 2 tetap bisa dipulihkan, lalu dimigrasi saat dibuka.

### 5.4 Struktur kode [Claude]
- Domain:
  - `ExamAttempt` (entity).
  - `exam_rules.dart`: fungsi murni untuk status ujian per level, level kunci, nilai lulus, dan kartu yang dijadwalkan ulang dari jawaban salah.
  - `ExamService`: menyusun soal dan menyimpan hasil, memakai repository seperti `SessionEngine`.
- Repository:
  - Konten: `examWords(level)`.
  - `nextNewCards` dan `vocabQueue` menerima `lockedBelow`.
  - Pengguna: `latestExams()`, `unreviewedSince(cardIds, at)`, `recordExam(attempt, lapses)`.
- Sesi: `SessionEngine.start` membaca level kunci dan meneruskannya ke `nextNewCards`.
- Presentasi:
  - `presentation/exam/`: controller, layar, widget soal, dan widget hasil, masing-masing sekitar 100 baris atau kurang.
  - Blok ujian di beranda dan progres.

## 6. Pendekatan yang dipertimbangkan

| Pendekatan | Untung | Rugi | Keputusan |
|---|---|---|---|
| **A. Ujian sukarela; gagal mengunci level berikutnya** | Sesuai kata-kata Rizky (kunci adalah akibat gagal). Jalur tidak pernah macet karena belum ujian. | Ujian bisa dilewati tanpa diambil. | **Dipilih [Claude]** |
| B. Ujian wajib: level berikutnya terkunci sampai lulus | Lebih tegas | Bukan yang tertulis, dan menahan kanji baru begitu satu level selesai, saat kosakatanya masih banyak yang belum dikenalkan | Ditolak |
| C. Soal dari semua kata level N, termasuk yang belum diperkenalkan | Mirip JLPT sungguhan | Menguji kata yang belum diajarkan, dan jawaban salah tidak bisa dijadwalkan ulang karena kartunya belum ada | Ditolak |

Untuk 文脈規定, ada pertimbangan memakai kata dengan kelas kata berbeda sebagai pengecoh. Ini ditolak karena tetap tidak menjamin pengecoh salah, dan bisa ditebak dari tata bahasa saja.

## 7. Pengujian
- **Aturan (murni):**
  - Status ujian: belum terbuka (kanji belum semua, kata < 20), terbuka, gagal-menunggu, gagal-siap, dan lulus.
  - Level kunci dari beberapa percobaan.
  - Batas lulus 14/20.
  - Kartu yang dijadwalkan ulang: 漢字読み, 表記 dengan dan tanpa kartu `tulis:`, kanji yang berbeda posisi, panjang berbeda, dan duplikat.
- **Repository (`content.db` asli):**
  - `examWords(5)` hanya kata N5 berkanji yang punya kartu `baca:`.
  - `nextNewCards` dengan `lockedBelow: 5` tidak memberi kanji N4 atau kata N4, tapi tetap memberi kanji prioritas.
  - `recordExam` menyimpan percobaan dan kartu Lupa dalam satu transaksi.
  - `unreviewedSince` menghitung kartu yang belum dinilai lagi.
  - Migrasi 2 → 3.
- **Layanan:** soal yang disusun berjumlah 20, 10 + 10, tanpa kata ganda. Pengecoh tidak sama dengan jawaban. Konteks kalimat mengikuti 3.2.
- **Layar:**
  - Beranda menampilkan ketiga keadaan blok ujian.
  - Ujian dari awal sampai hasil (lulus dan gagal).
  - Keluar dengan konfirmasi.
  - Progres menampilkan hasil ujian.
  - Layout layar kecil, terang dan gelap.
- **Pipeline:** charset memuat ＿.
