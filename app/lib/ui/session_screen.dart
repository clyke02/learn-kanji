import 'package:material_ui/material_ui.dart';

import 'widgets/state_views.dart';

// Sementara: diisi di task berikutnya.
class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key, this.extraNew = 0, });

  final int extraNew;

  @override
  Widget build(BuildContext context) => const Scaffold(body: EmptyView(''));
}
