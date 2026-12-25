import '../lib/services/study_pause_clock.dart';

void main() {
  final clock = StudyPauseClock();
  int tick(int s, {bool active = true, int cid = 1}) =>
      clock.sample(Duration(seconds: s), ('BV1', cid), eligible: active);
  assert(tick(0) == 0);
  for (var i = 1; i <= 1800; i++) {
    assert(tick(i) == 1);
  }
  clock.suspend();
  assert(tick(5000) == 0);
  assert(tick(5001, active: false) == 0);
  assert(tick(5002) == 0);
  for (var i = 5003; i <= 6802; i++) {
    assert(tick(i) == 1);
  }
  assert(tick(6803) == 0);
  clock.suspend();
  assert(tick(7000) == 0 && tick(7001) == 0);
  clock.reset();
  assert(tick(7002) == 0 && tick(7003) == 1);
  assert(tick(7004, cid: 2) == 0);
  assert(tick(7400, cid: 2) == 0);
  assert(tick(7401, cid: 2) == 1);
  print('pause clock OK');
}
