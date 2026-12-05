import 'dart:io';

/// Lokasi data aplikasi dan cara membuka ulang DB (dipakai setelah restore).
class AppEnv {
  const AppEnv({required this.dir, required this.restart});

  final Directory dir;
  final Future<void> Function() restart;

  File get userDb => File('${dir.path}/user.db');
}
