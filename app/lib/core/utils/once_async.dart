/// Menjalankan proses async (mis. inisialisasi plugin) satu kali. Panggilan bersamaan berbagi proses
/// yang sama. Kalau gagal, hasilnya tidak disimpan, jadi panggilan berikutnya mencoba lagi.
class OnceAsync {
  OnceAsync(this._run);

  final Future<void> Function() _run;
  Future<void>? _done;

  Future<void> call() => _done ??= () async {
        try {
          await _run();
        } catch (_) {
          _done = null;
          rethrow;
        }
      }();
}
