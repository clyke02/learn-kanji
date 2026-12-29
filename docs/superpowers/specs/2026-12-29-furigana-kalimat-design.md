# Furigana di kalimat (desain singkat + langkah)

## Maksud
Rizky ingin tahu cara baca kalimat (latihan dan contoh kalimat). Dipilih furigana di atas kanji, bukan
romaji: mata tetap di tulisan Jepang asli, bacaan menempel di kanjinya, dan Rizky sudah lancar kana.

## Yang dibuat
- Pipeline: kolom `sentence.ruby` = kelompok furigana `awal,panjang,bacaan;…` (offset UTF-16 di `ja`, bacaan
  hiragana) dari transkripsi Tatoeba. Per kanji kalau Tatoeba memecah bacaannya, per kelompok kalau tidak.
  Bacaan kosong dan kelompok yang bacaannya sama dengan tulisannya dilewati. NULL tanpa transkripsi.
  Laporan: "- Kalimat berfurigana: N".
- App: `ExampleSentence.ruby`. Kelompok yang menimpa kata itu dibuang kalau bacaan kata tidak cocok
  kamus (`r_start` NULL), aturan yang sama dengan romaji.
- Widget `FuriganaText`: kana kecil (0,5×) di atas kelompoknya; bagian kata bisa tebal atau diganti `＿＿`
  (tanpa furigana di situ).
- Dipakai di: contoh kalimat (detail kata, latihan sesudah menjawab) dan kalimat latihan sebelum menjawab.
  Ujian tetap tanpa furigana. Romaji tetap di baris bawah.

## Pendekatan
- Dipilih: furigana dari data Tatoeba yang sudah dipakai untuk romaji; offset disimpan di DB.
- Ditolak: romaji saja di latihan (lebih cepat, kurang efektif); menghitung furigana di app (butuh kamus
  morfologi di HP).

## Langkah
1. Pipeline `ruby_groups(ja, furigana)` + kolom + laporan (tes pytest dulu).
2. Bangun ulang `content.db` (`build`, lalu `app`).
3. App: entitas + repository (tes content_repo), widget + pemakaian (tes widget).
