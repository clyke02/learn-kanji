# Latihan: lengkapi kalimat (desain singkat)

## Maksud

Rizky minta menu baru untuk mini quiz "kaya sambung kalimat" dan memilih bentuk A: pilih kata yang hilang
dari kalimat. Tujuannya latihan ringan di luar sesi ulangan: melihat kata yang sudah dipelajari dipakai di
kalimat utuh, lalu membaca kalimat itu (romaji dan terjemahan) sesudah menjawab.

## Yang dibuat

- Tab keempat **練 Latihan** di navbar: Belajar, Kamus, Latihan, Progres.
- Tab itu berisi satu bagian "Lengkapi kalimat" (penjelasan singkat + tombol **Mulai**). Mode susun
  kalimat (B) bisa menyusul di tab yang sama.
- **Mulai** membuka layar quiz: sampai 10 soal. Tiap soal:
  - kalimat Jepang dengan kata itu diganti `＿＿`, terjemahannya di bawah sebagai petunjuk arti;
  - 4 pilihan tulisan kata (jawaban + 3 pengecoh), diacak.
- Sesudah memilih: pilihan ditandai (benar / pilihanmu), kalimat utuh tampil dengan kata ditebalkan,
  romaji (kalau ada) dan terjemahan, lalu tombol **Lanjut**.
- Akhir: "8 / 10 benar", daftar yang salah (tulisan, bacaan, pilihanmu), tombol **Main lagi** dan **Selesai**.
- Tidak ada yang disimpan; jadwal ulangan tidak berubah. Keluar kapan saja tanpa konfirmasi.

## Aturan soal

- Kata soal: kata yang sudah punya kartu baca (`baca:<id>` di `card_states`), level berapa pun.
- Kalimat: kalimat contoh kata itu yang memuat tulisan kata **persis** (`ExampleSentence.word == written`),
  supaya bentuk berubah (休んだ vs 休む) tidak membocorkan atau membingungkan jawaban. Aturan yang sama
  dengan ujian. Satu soal per kata, kata acak.
- Pengecoh: tulisan kata lain yang sudah punya kartu baca, berbeda dari jawaban dan tidak muncul di kalimat.
  Didahulukan yang huruf terakhirnya sama dengan jawaban (休む → 読む, 住む), supaya bentuk kata tidak
  langsung membuang pilihan; sisanya acak.
- Kata tanpa 3 pengecoh dilewati. Tanpa satu soal pun: "Belum cukup kata yang dipelajari untuk latihan."

## Pendekatan

- **Dipilih:** data dari `content.db` yang sudah ada (kalimat + span kata + romaji + terjemahan), soal
  disusun di aplikasi. Tanpa perubahan pipeline.
- Ditolak: menyimpan hasil latihan (tidak diminta, dan latihan tidak boleh memengaruhi jadwal);
  pengecoh dari `vocab_distractor` jenis tulis (itu kata yang mirip rupanya, bukan kata yang mungkin
  mengisi kalimat, dan sering bukan kata yang sudah dipelajari).

## Ikut diperbaiki (navbar yang disentuh)

- Kanji tab yang terpilih tidak terlihat (warna ikon terpilih = warna latar). Ikon terpilih pakai tinta,
  lainnya abu, sama dengan labelnya.
- Tombol back di tab selain Belajar pindah ke tab Belajar dulu, baru keluar dari app.

## Diserahkan ke pembuat

Nama kelas dan file, teks kecil di layar, letak tombol mengikuti layar ujian yang sudah ada.
