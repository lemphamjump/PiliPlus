import 'dart:async';
import 'dart:io' show HttpClient, HttpDate;

import 'package:PiliPlus/models/common/study_up.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

/// 网课时长换普通视频额度的专注模式。
///
/// 规则：
///  - 5 分钟网课 = 1 分钟普通视频；
///  - 每日 4 点清零「今日额度」和「今日网课时长」，欠款永久累计；
///  - 可预支 15 分钟，永久有效，由网课时长按同样比例归还；
///  - 网课/助眠 UP 主的视频随时可看，普通视频在专注时段内需消耗额度；
///  - 时间以网络时间为准，改系统时间无效。
class FocusMode extends GetxService {
  static FocusMode? _instance;

  static FocusMode get instance {
    _instance ??= Get.put(FocusMode());
    return _instance!;
  }

  /// 是否处于设定的专注时段
  final RxBool isActive = false.obs;

  /// 是否处于休息时间
  final RxBool onBreak = false.obs;

  /// 是否处于 0:00–10:00 助眠时段
  final RxBool sleepTime = false.obs;

  /// 今日网课兑换的额度（秒）
  final RxInt earned = 0.obs;

  /// 预支的额度（秒，永久）
  final RxInt borrowed = 0.obs;

  /// 预支欠款（秒，永久）
  final RxInt debt = 0.obs;

  /// 今日网课观看时长（秒）
  final RxInt studyToday = 0.obs;

  /// 当前正在播放的视频的 UP 主 mid（由视频页写入）
  int? currentOwnerMid;

  int? _lastMid;
  final Stopwatch _tickSw = Stopwatch()..start();
  Duration _lastTickElapsed = Duration.zero;
  int _tickAccumMs = 0;

  int _lastPosition = -1;
  int _remainder = 0;
  String _dayKey = '';

  Timer? _timer;
  final Stopwatch _sw = Stopwatch()..start();
  DateTime _serverBase = DateTime.now();
  Duration _elapsedBase = Duration.zero;
  bool _timeSynced = false;
  DateTime? _lastSyncAt;
  DateTime? _breakUntil;
  DateTime? _lastPersistAt;
  DateTime _lastBlockToast = DateTime.fromMillisecondsSinceEpoch(0);
  bool _wasLocked = false;

  /// 以网络时间为准的当前时间；未同步成功时退回系统时间。
  DateTime get now => _timeSynced
      ? _serverBase.add(_sw.elapsed - _elapsedBase)
      : DateTime.now();

  bool get enabled => Pref.focusEnabled;

  int get startMinute => Pref.focusStartMinute;

  int get endMinute => Pref.focusEndMinute;

  int get totalCredit => earned.value + borrowed.value;

  /// 专注时段内且不在休息中：界面锁定为网课页
  bool get locked => isActive.value && !onBreak.value;

  @override
  void onInit() {
    super.onInit();
    _load();
    evaluate();
    syncTime();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      evaluate();
      final last = _lastSyncAt;
      if (last == null ||
          DateTime.now().difference(last) > const Duration(minutes: 5)) {
        syncTime();
      }
    });
  }

  void _load() {
    earned.value = Pref.focusCreditEarned;
    borrowed.value = Pref.focusCreditBorrowed;
    debt.value = Pref.focusDebt;
    studyToday.value = Pref.focusStudySeconds;
    _remainder = Pref.focusStudyRemainder;
    _dayKey = Pref.focusDayKey;
    _rollDay();
  }

  Future<void> syncTime() async {
    _lastSyncAt = DateTime.now();
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(Uri.parse('https://www.bilibili.com/'));
      req.headers.set('user-agent', 'Mozilla/5.0');
      final resp = await req.close();
      resp.drain<void>();
      final date = resp.headers.value('date');
      client.close(force: true);
      if (date != null) {
        // 服务器返回的是 GMT，转本地时区后与本地时段比较
        _serverBase = HttpDate.parse(date).toLocal();
        _elapsedBase = _sw.elapsed;
        _timeSynced = true;
        evaluate();
      }
    } catch (_) {
      // 离线时沿用上一次结果或系统时间
    }
  }

  /// 每天 4 点作为一个“天”的边界
  String get _keyOfNow {
    final ref = now.subtract(const Duration(hours: 4));
    return '${ref.year}-${ref.month.toString().padLeft(2, '0')}-'
        '${ref.day.toString().padLeft(2, '0')}';
  }

  void _rollDay() {
    final key = _keyOfNow;
    if (_dayKey == key) return;
    _dayKey = key;
    earned.value = 0;
    studyToday.value = 0;
    _remainder = 0;
    _save();
  }

  bool get _inFocusWindow {
    if (!enabled) return false;
    final start = startMinute;
    final end = endMinute;
    if (start == end) return false;
    final minute = now.hour * 60 + now.minute;
    if (start < end) {
      return minute >= start && minute < end;
    }
    return minute >= start || minute < end;
  }

  bool get _inSleepWindow {
    final hour = now.hour;
    return hour >= 0 && hour < 10;
  }

  void evaluate() {
    _rollDay();
    final active = _inFocusWindow;
    if (isActive.value != active) isActive.value = active;
    final sleep = _inSleepWindow;
    if (sleepTime.value != sleep) sleepTime.value = sleep;
    if (_breakUntil != null && !now.isBefore(_breakUntil!)) {
      _breakUntil = null;
      onBreak.value = false;
    }
    final lockedNow = locked;
    if (lockedNow && !_wasLocked) {
      // 进入专注/休息结束：把设置、播放等已压栈页面弹回主页，
      // 主页被网课页接管。
      try {
        if (Get.currentRoute != '/' && Get.key.currentState != null) {
          Get.until((route) => route.isFirst);
        }
      } catch (_) {}
    }
    _wasLocked = lockedNow;
  }

  /// 刷新设置（开关、时段改动后调用）
  void refresh() => evaluate();

  // ---------------------------------------------------------------- 额度

  void _save() {
    GStorage.setting
      ..put(SettingBoxKey.focusCreditEarned, earned.value)
      ..put(SettingBoxKey.focusCreditBorrowed, borrowed.value)
      ..put(SettingBoxKey.focusDebt, debt.value)
      ..put(SettingBoxKey.focusStudySeconds, studyToday.value)
      ..put(SettingBoxKey.focusStudyRemainder, _remainder)
      ..put(SettingBoxKey.focusDayKey, _dayKey);
    _lastPersistAt = DateTime.now();
  }

  void _saveThrottled() {
    final last = _lastPersistAt;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 5)) {
      return;
    }
    _save();
  }

  /// 发生专注时段内的网课观看（秒）
  void addStudySeconds(int seconds) {
    if (seconds <= 0) return;
    studyToday.value += seconds;
    _remainder += seconds;
    final gained = _remainder ~/ 5;
    _remainder %= 5;
    if (gained > 0) {
      var rest = gained;
      if (debt.value > 0) {
        final pay = rest > debt.value ? debt.value : rest;
        debt.value -= pay;
        rest -= pay;
      }
      if (rest > 0) earned.value += rest;
    }
    _saveThrottled();
  }

  /// 预支 15 分钟额度，永久有效，欠款靠网课归还。
  /// 上一次预支的欠款还清之前不能再次预支。
  void borrow15() {
    if (debt.value > 0) {
      SmartDialog.showToast('上次预支还没还完，先看网课归还');
      return;
    }
    borrowed.value += 15 * 60;
    debt.value += 15 * 60;
    _save();
    SmartDialog.showToast('已预支 15 分钟，需要通过观看网课归还');
  }

  bool get canBorrow => debt.value == 0;

  /// 可用额度是否足够支付指定时长的休息（1 分钟休息 = 1 分钟额度）
  bool canBreakMinutes(int minutes) => totalCredit >= minutes * 60;

  /// 申请休息会立即按休息时长扣除可用额度，额度不足不能申请；
  /// 休息期间不限额、也不累计。
  void requestBreak(int minutes) {
    final cost = minutes * 60;
    if (!canBreakMinutes(minutes)) {
      SmartDialog.showToast('可用额度不足 $minutes 分钟，先看网课攒额度');
      return;
    }
    var need = cost;
    if (earned.value > 0) {
      final use = need > earned.value ? earned.value : need;
      earned.value -= use;
      need -= use;
    }
    if (need > 0 && borrowed.value > 0) {
      final use = need > borrowed.value ? borrowed.value : need;
      borrowed.value -= use;
      need -= use;
    }
    _save();
    _breakUntil = now.add(Duration(minutes: minutes));
    onBreak.value = true;
    evaluate();
    SmartDialog.showToast('已扣除 $minutes 分钟额度，休息 $minutes 分钟');
  }

  bool get hasBreak => _breakUntil != null && now.isBefore(_breakUntil!);

  /// 当前视频是否允许播放（用于提示/兜底判断）
  bool shouldBlock(int? mid) {
    if (!isActive.value || onBreak.value) return false;
    if (studyUpOf(mid) != null) return false;
    if (sleepTime.value && sleepUpOf(mid) != null) return false;
    return totalCredit <= 0;
  }

  // 暂停时间单独结算，恢复播放时不能再按进度回调补记一次。
  void resetPlaybackBaseline() => _lastTickElapsed = _tickSw.elapsed;

  /// 播放器每前进一秒调用一次。
  /// 返回 true 表示额度耗尽，调用方应暂停播放。
  bool onPlaybackPosition(int? mid, int posSeconds) {
    // 用真实流逝时间计费（1 秒烧 1 秒），避免倍速播放少扣额度
    final elapsed = _tickSw.elapsed;
    final elapsedMs = (elapsed - _lastTickElapsed).inMilliseconds;
    _lastTickElapsed = elapsed;
    if (mid != _lastMid) {
      _lastMid = mid;
      _lastPosition = posSeconds;
      _tickAccumMs = 0;
      return false;
    }
    final prev = _lastPosition;
    _lastPosition = posSeconds;
    if (posSeconds <= prev) return false; // 暂停或回退
    if (elapsedMs <= 0) return false;

    if (!isActive.value || onBreak.value) return false;
    _tickAccumMs += elapsedMs;
    var delta = _tickAccumMs ~/ 1000;
    if (delta <= 0) return false;
    _tickAccumMs %= 1000;
    if (delta > 3) delta = 3; // 长时间无事件（暂停/切后台）最多按 3 秒算

    if (studyUpOf(mid) != null) {
      addStudySeconds(delta);
      return false;
    }
    if (sleepTime.value && sleepUpOf(mid) != null) {
      return false;
    }

    var need = delta;
    if (earned.value > 0) {
      final use = need > earned.value ? earned.value : need;
      earned.value -= use;
      need -= use;
    }
    if (need > 0 && borrowed.value > 0) {
      final use = need > borrowed.value ? borrowed.value : need;
      borrowed.value -= use;
      need -= use;
    }
    _saveThrottled();
    if (need > 0 &&
        DateTime.now().difference(_lastBlockToast) >
            const Duration(seconds: 8)) {
      _lastBlockToast = DateTime.now();
      SmartDialog.showToast('专注额度已用完，看会儿网课再回来');
    }
    return need > 0;
  }

  static String formatMinute(int minute) {
    final h = (minute ~/ 60) % 24;
    final m = minute % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  static String formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}秒';
    final m = seconds ~/ 60;
    if (m < 60) return '$m分钟';
    return '${m ~/ 60}小时${m % 60}分';
  }

  String get windowText =>
      '${formatMinute(startMinute)} - ${formatMinute(endMinute)}';

  @override
  void onClose() {
    _timer?.cancel();
    _timer = null;
    _save();
    super.onClose();
  }
}
