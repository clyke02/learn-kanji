import 'package:get/get.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';

typedef ProgressData = ({Map<int, LevelProgress> levels, int reviewsToday});

class ProgressController extends GetxController with AsyncLoader {
  final UserRepository _user = Get.find();
  final ContentRepository _content = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();

  final state = Rx<AsyncState<ProgressData>>(const AsyncLoading());

  @override
  void onInit() {
    super.onInit();
    load();
    ever(_changes.version, (_) => load());
  }

  Future<void> load() => loadInto(state, () async => (
        levels: await _content.levelProgress(),
        reviewsToday: await _user.reviewsOn(_clock.now()),
      ));
}
