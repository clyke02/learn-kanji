/// Ringkasan belajar untuk layar Progres.
class StudyStats {
  const StudyStats({required this.accuracy30, required this.streak, required this.last14});

  /// Bagian penilaian selain Lupa dalam 30 hari lokal terakhir (termasuk hari ini). Null kalau belum ada.
  final double? accuracy30;

  /// Hari berturut-turut dengan minimal satu penilaian, berakhir hari ini atau kemarin.
  final int streak;

  /// Jumlah penilaian per hari lokal, 14 item, urut lama → baru (hari ini terakhir).
  final List<({DateTime day, int reviews})> last14;
}
