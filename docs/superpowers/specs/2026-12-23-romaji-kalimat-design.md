# Romaji di bawah kalimat contoh (desain singkat)

## Maksud

Rizky minta romaji untuk kalimat contoh "agar saya bisa tau cara baca tiap kanji di kalimatnya". Rizky
menyetujui satu baris romaji di bawah kalimat Jepang (2026-12-23).

## Pendekatan

- **Dipilih: baris romaji berspasi per kata.** Bacaan kanji diambil dari transkripsi furigana Tatoeba
  (`jpn_transcriptions.tsv.bz2`, format `[帽子|ぼう|し]`), dan batas kata dari baris B Tanaka Corpus yang sudah
  dipakai bagian 4.
- Ditolak: furigana hiragana di atas kanji. Rizky meminta romaji.
- Ditolak: romaji tanpa batas kata. Hasilnya susah dibaca, dan partikel は ikut tertulis "ha".

## Aturan

- **Kecocokan transkripsi.** Transkripsi dipakai hanya kalau teksnya, setelah tanda furigana dibuang, sama
  persis dengan kalimat. Yang sudah dicek manusia (kolom pengguna terisi) didahulukan.
- **Segmentasi.** Bentuk kata baris B dicari berurutan di kalimat. Teks di antaranya menjadi segmen
  sendiri, dan segmen dipisah spasi.
- **Partikel.** Token baris B yang persis `は` ditulis `wa`, dan `へ` ditulis `e`. `を` sudah `o` lewat
  `to_romaji`.
- **Tanda baca.** `。、！？「」『』（）…・～〜` diganti padanan Latin. Tidak ada spasi sebelum tanda penutup.
- **Tanpa romaji.** Kalimat tanpa transkripsi yang cocok, atau yang romajinya masih memuat huruf Jepang,
  tidak diberi romaji (`NULL`). App tidak menampilkan baris itu.
- **Kata yang dipelajari ditebalkan di romaji.** Yang ditebalkan adalah segmen-segmen yang tumpang-tindih
  dengan rentang kata di kalimat. Rentangnya disimpan per tautan (`vocab_sentence.r_start`, `r_len`,
  satuan UTF-16).
- **Tampilan.** Di `ExampleSentences` (detail kosakata dan pelajaran kartu baru): kalimat, lalu romaji
  (gaya redup, ukuran 14), lalu terjemahan.
- **Ujian.** Ujian tetap tanpa romaji (aturan bagian 5).
- **user.db tidak berubah.** Hanya `content.db` yang berubah, dan versinya naik otomatis saat build.

## Batas yang diketahui

- **[Claude] Bacaan otomatis tidak dikoreksi.** Sekitar 73% transkripsi Tatoeba dibuat otomatis dan
  kadang salah (contoh: 稼いだ金 terbaca "kin"). Tidak dikoreksi manual.
- **[Claude] っ di akhir segmen hilang** (えっ menjadi "e"), mengikuti perilaku `to_romaji`.
