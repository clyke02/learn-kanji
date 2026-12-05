/// Sumber waktu yang bisa diganti di test.
class Clock {
  Clock([DateTime Function()? now]) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  DateTime now() => _now();
}
