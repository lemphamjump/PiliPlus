import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/member.dart';
import 'package:PiliPlus/models/common/member/archive_order_type_app.dart';
import 'package:PiliPlus/models/common/member/archive_sort_type_app.dart';
import 'package:PiliPlus/models/common/member/contribute_type.dart';
import 'package:PiliPlus/models/common/study_up.dart';
import 'package:PiliPlus/models_new/space/space_archive/item.dart';
import 'package:get/get.dart';

/// 网课页数据：按 UP 主缓存最近投稿。
class StudyController extends GetxController {
  final Map<int, RxList<SpaceArchiveItem>> _items = {};
  final Map<int, RxBool> _loading = {};
  final Map<int, RxnString> _error = {};

  RxList<SpaceArchiveItem> itemsOf(int mid) =>
      _items.putIfAbsent(mid, () => <SpaceArchiveItem>[].obs);

  RxBool loadingOf(int mid) => _loading.putIfAbsent(mid, () => false.obs);

  RxnString errorOf(int mid) => _error.putIfAbsent(mid, () => RxnString());

  @override
  void onInit() {
    super.onInit();
    sync();
  }

  /// 老师列表变化后补加载新增老师的投稿；已加载的保持缓存。
  void sync() {
    for (final up in allStudyUps) {
      load(up);
    }
  }

  Future<void> load(StudyUp up, {bool refresh = false}) async {
    if (loadingOf(up.mid).value) return;
    if (!refresh && itemsOf(up.mid).isNotEmpty) return;
    loadingOf(up.mid).value = true;
    errorOf(up.mid).value = null;
    final res = await MemberHttp.spaceArchive(
      type: ContributeType.video,
      mid: up.mid,
      pn: 1,
      order: ArchiveOrderTypeApp.pubdate,
      sort: ArchiveSortTypeApp.values.first,
    );
    switch (res) {
      case Success(:final response):
        final list = response.item ?? [];
        itemsOf(up.mid).assignAll(list.take(12));
      case Error(:final errMsg):
        errorOf(up.mid).value = errMsg;
      case Loading():
        break;
    }
    loadingOf(up.mid).value = false;
  }
}
