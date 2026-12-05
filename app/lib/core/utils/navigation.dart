import 'package:material_ui/material_ui.dart';

extension NavigationX on BuildContext {
  /// Buka layar baru di atas layar sekarang.
  Future<T?> push<T>(Widget screen) => Navigator.of(this).push<T>(MaterialPageRoute<T>(builder: (_) => screen));

  void pop<T>([T? result]) => Navigator.of(this).pop<T>(result);
}
