enum AppThemeMode { system, light, dark }

class Settings {
  int newPerDay = 15;
  bool romaji = true;

  /// 0 = rem mati.
  int brakeLimit = 200;
  AppThemeMode themeMode = AppThemeMode.system;
  DateTime? lastBackupAt;
}
