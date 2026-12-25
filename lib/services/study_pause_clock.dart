/// 每个播放页独立计时。离开前台只停表，实际恢复播放或切换视频才重置。
class StudyPauseClock {
  static const _limit = Duration(hours: 1);
  Duration _elapsed = Duration.zero;
  Duration? _since;
  Object? _video;

  bool get hasPause => _since != null || _elapsed > Duration.zero;

  void reset() {
    _since = null;
    _elapsed = Duration.zero;
  }

  void suspend() => _since = null;

  int sample(Duration now, Object video, {required bool eligible}) {
    if (_video != video) {
      reset();
      _video = video;
    }
    final last = _since;
    _since = eligible ? now : null;
    if (!eligible || last == null || _elapsed >= _limit) return 0;
    final delta = now - last;
    // 不补发系统挂起或事件循环长时间停顿造成的空档。
    if (delta.isNegative || delta > const Duration(seconds: 3)) return 0;
    final before = _elapsed.inSeconds;
    _elapsed += delta;
    if (_elapsed > _limit) _elapsed = _limit;
    return _elapsed.inSeconds - before;
  }
}
