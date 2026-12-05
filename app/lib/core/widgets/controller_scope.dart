import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// Daftarkan controller GetX selama widget ini hidup (tag unik, jadi layar yang sama boleh bertumpuk),
/// lalu hapus saat widget dibuang.
class ControllerScope<T extends GetxController> extends StatefulWidget {
  const ControllerScope({super.key, required this.create, required this.builder});

  final T Function() create;
  final Widget Function(BuildContext context, T controller) builder;

  @override
  State<ControllerScope<T>> createState() => _ControllerScopeState<T>();
}

class _ControllerScopeState<T extends GetxController> extends State<ControllerScope<T>> {
  static int _seq = 0;
  late final String _tag = '${T}_${_seq++}';
  late final T _controller = Get.put<T>(widget.create(), tag: _tag);

  @override
  void dispose() {
    Get.delete<T>(tag: _tag, force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
