const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// `Sabtu, 5 Des`
String formatTanggal(DateTime d) => '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]}';

/// `5/12/2026`
String formatTanggalPendek(DateTime d) => '${d.day}/${d.month}/${d.year}';

/// Menit dibulatkan ke atas: 675 dtk → 12.
int ceilMinutes(Duration d) => (d.inSeconds + 59) ~/ 60;

/// Menit sejak 00.00 → "19.00".
String formatClock(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}.${(minutes % 60).toString().padLeft(2, '0')}';
