import 'package:get/get.dart';

/// Penanda bahwa data pengguna berubah. Controller yang menampilkan ringkasan memuat ulang
/// lewat `ever(changes.version, ...)`.
class DataChanges extends GetxService {
  final version = 0.obs;

  void notify() => version.value++;
}
