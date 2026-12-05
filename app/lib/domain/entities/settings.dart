enum AppThemeMode { system, light, dark }

class Settings {
  /// Kartu baru (kanji dan kata) per hari. Disimpan dengan kunci `newCardsPerDay`.
  int newPerDay = 25;
  bool romaji = true;

  /// 0 = rem mati.
  int brakeLimit = 200;
  AppThemeMode themeMode = AppThemeMode.system;
  DateTime? lastBackupAt;

  /// Jam pengingat harian dalam menit sejak 00.00. Null = mati.
  int? reminderMinutes;
}
