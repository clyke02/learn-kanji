import 'package:material_ui/material_ui.dart';

import '../state/async_state.dart';
import 'state_views.dart';

/// Tampilkan memuat / galat / data dari satu [AsyncState].
class AsyncStateView<T> extends StatelessWidget {
  const AsyncStateView({
    super.key,
    required this.state,
    required this.builder,
    required this.errorMessage,
    this.onRetry,
  });

  final AsyncState<T> state;
  final Widget Function(T value) builder;
  final String errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => switch (state) {
        AsyncLoading() => const LoadingView(),
        AsyncFailure() => ErrorView(errorMessage, onRetry: onRetry),
        AsyncData(:final value) => builder(value),
      };
}
