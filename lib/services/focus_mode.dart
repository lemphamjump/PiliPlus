import 'dart:async';

import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';

/// 强专注模式。
///
/// 开启后，在设定的时段内 App 只渲染「网课」页（仅包含白名单里的 UP 主），
/// 底部导航、首页搜索、我的等入口都会被临时隐藏，直到时段结束。
class FocusMode extends GetxService {
  static FocusMode get instance {
    _instance ??= Get.put(FocusMode());
    return _instance!;
  }

  static FocusMode? _instance;

  final RxBool isActive = false.obs;

  Timer? _timer;

  bool get enabled => Pref.focusEnabled;

  int get startMinute => Pref.focusStartMinute;

  int get endMinute => Pref.focusEndMinute;

  @override
  void onInit() {
    super.onInit();
    evaluate();
    _timer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => evaluate(),
    );
  }

  /// 当前是否处在专注时段内（支持跨零点，如 22:00–02:00）。
  bool get inWindow {
    if (!enabled) return false;
    final start = startMinute;
    final end = endMinute;
    if (start == end) return false;
    final now = DateTime.now();
    final minute = now.hour * 60 + now.minute;
    if (start < end) {
      return minute >= start && minute < end;
    }
    return minute >= start || minute < end;
  }

  void evaluate() {
    final active = inWindow;
    if (isActive.value != active) {
      isActive.value = active;
      if (active) {
        // 进入专注时段：把播放页/搜索页等已压栈的页面全部弹回主页，
        // 随后主页会被网课页接管。
        try {
          if (Get.currentRoute != '/' && Get.key.currentState != null) {
            Get.until((route) => route.isFirst);
          }
        } catch (_) {}
      }
    }
  }

  /// 刷新设置后立刻重算一次（开关、时段改动时调用）。
  void refresh() => evaluate();

  static String formatMinute(int minute) {
    final h = (minute ~/ 60) % 24;
    final m = minute % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  String get windowText =>
      '${formatMinute(startMinute)} - ${formatMinute(endMinute)}';

  @override
  void onClose() {
    _timer?.cancel();
    _timer = null;
    super.onClose();
  }
}
