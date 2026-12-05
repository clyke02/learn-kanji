import 'package:get/get.dart';

/// Keadaan data yang dimuat secara asinkron.
sealed class AsyncState<T> {
  const AsyncState();
}

class AsyncLoading<T> extends AsyncState<T> {
  const AsyncLoading();
}

class AsyncData<T> extends AsyncState<T> {
  const AsyncData(this.value);
  final T value;
}

class AsyncFailure<T> extends AsyncState<T> {
  const AsyncFailure(this.error);
  final Object error;
}

extension AsyncStateX<T> on AsyncState<T> {
  T? get valueOrNull => switch (this) {
        AsyncData(:final value) => value,
        _ => null,
      };
}

/// Muat data ke [target]. Data lama tetap tampil selama memuat ulang (tanpa kedip).
mixin AsyncLoader on GetxController {
  Future<void> loadInto<T>(Rx<AsyncState<T>> target, Future<T> Function() fetch) async {
    try {
      target.value = AsyncData(await fetch());
    } catch (e) {
      target.value = AsyncFailure(e);
    }
  }
}
