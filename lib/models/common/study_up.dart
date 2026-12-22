import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:get/get.dart';

/// 网课页的 UP 主白名单。
///
/// 内置账号均已人工核验（2026-12）：粉丝过万、近期有正常更新、无同名冒充号。
/// 非专注时段可在设置 → 强专注模式 → 管理网课老师 中按 UID 增删，
/// 自定义条目会保存在本机设置里，网课页与专注模式同步生效。
class StudyUp {
  const StudyUp({
    required this.mid,
    required this.name,
    required this.subject,
    required this.avatar,
    required this.fans,
  });

  final int mid;
  final String name;
  final String subject;
  final String avatar;
  final String fans;

  Map<String, dynamic> toJson() => {
    'mid': mid,
    'name': name,
    'subject': subject,
    'avatar': avatar,
    'fans': fans,
  };

  factory StudyUp.fromJson(Map<String, dynamic> json) {
    final rawMid = json['mid'];
    final mid = rawMid is int ? rawMid : int.tryParse('$rawMid') ?? 0;
    String read(String key) {
      final v = json[key];
      return v is String ? v : '${v ?? ''}';
    }

    return StudyUp(
      mid: mid,
      name: read('name'),
      subject: read('subject'),
      avatar: read('avatar'),
      fans: read('fans'),
    );
  }
}

const List<StudyUp> builtInStudyUps = [
  StudyUp(
    mid: 14229967,
    name: '一数',
    subject: '高中数学',
    avatar: 'https://i1.hdslb.com/bfs/face/812281bada7d323c23c6e1e2e92749bd29b7d7c6.jpg',
    fans: '2718.7万',
  ),
  StudyUp(
    mid: 2918884,
    name: 'ToMath小火车',
    subject: '高中数学',
    avatar: 'https://i1.hdslb.com/bfs/face/49c1c9774588cdd8b521f887e7fc938c46d713bf.jpg',
    fans: '40.2万',
  ),
  StudyUp(
    mid: 1956704656,
    name: '橘子zhen好吃',
    subject: '高考数学',
    avatar: 'https://i1.hdslb.com/bfs/face/ced5cbcb91877f9d9b23830f24de835c670414af.jpg',
    fans: '52.5万',
  ),
  StudyUp(
    mid: 530861196,
    name: '赫敏的小哆啦',
    subject: '高考物理',
    avatar: 'https://i0.hdslb.com/bfs/face/8a08360b77e28c6cfc9d9d4beb873e9e2fc3bf5a.jpg',
    fans: '3.9万',
  ),
  StudyUp(
    mid: 2093318319,
    name: '追梦bio',
    subject: '高考生物',
    avatar: 'https://i0.hdslb.com/bfs/face/6dc05c8992fd2baacc5705c9a21c967d7efaf5c4.jpg',
    fans: '4.1万',
  ),
  StudyUp(
    mid: 23630128,
    name: 'HuangFuRen',
    subject: '高考物理',
    avatar: 'https://i1.hdslb.com/bfs/face/ee9f604b328f538da350b939e41c80b6240ff1ec.png',
    fans: '1299万',
  ),
  StudyUp(
    mid: 3493265319922503,
    name: 'illusiondreams',
    subject: '高考英语',
    avatar: 'https://i0.hdslb.com/bfs/face/6364b7f4bbb27d56dd3e14db6326f88c56520376.jpg',
    fans: '6.2万',
  ),
];

final RxList<StudyUp> _customStudyUps = <StudyUp>[].obs;
final RxList<int> _hiddenStudyUpMids = <int>[].obs;
bool _studyUpStoreLoaded = false;

/// 在 App 启动时预加载本地保存的老师列表，避免在第一次界面构建时改响应式列表。
void ensureStudyUpStoreLoaded() => _ensureStudyUpStoreLoaded();

void _ensureStudyUpStoreLoaded() {
  if (_studyUpStoreLoaded) return;
  _studyUpStoreLoaded = true;
  final rawCustom = GStorage.setting.get(SettingBoxKey.customStudyUps);
  if (rawCustom is List) {
    for (final item in rawCustom) {
      if (item is! Map) continue;
      try {
        final up = StudyUp.fromJson(Map<String, dynamic>.from(item));
        if (up.mid > 0 &&
            !_customStudyUps.any((e) => e.mid == up.mid) &&
            !builtInStudyUps.any((e) => e.mid == up.mid)) {
          _customStudyUps.add(up);
        }
      } catch (_) {}
    }
  }
  final rawHidden = GStorage.setting.get(SettingBoxKey.hiddenStudyUps);
  if (rawHidden is List) {
    for (final item in rawHidden) {
      final mid = item is int ? item : int.tryParse('$item');
      if (mid != null) _hiddenStudyUpMids.add(mid);
    }
  }
}

Future<void> _persistStudyUps() async {
  await Future.wait<void>([
    GStorage.setting.put(
      SettingBoxKey.customStudyUps,
      _customStudyUps.map((up) => up.toJson()).toList(),
    ),
    GStorage.setting.put(
      SettingBoxKey.hiddenStudyUps,
      _hiddenStudyUpMids.toList(),
    ),
  ]);
}

/// 当前生效的网课老师：内置（未隐藏）+ 自定义。
List<StudyUp> get studyUps {
  _ensureStudyUpStoreLoaded();
  // 先读取响应式长度，供网课页/管理页的 Obx 在增删后自动刷新。
  if (_hiddenStudyUpMids.isEmpty && _customStudyUps.isEmpty) {
    return builtInStudyUps;
  }
  return [
    for (final up in builtInStudyUps)
      if (!_hiddenStudyUpMids.contains(up.mid)) up,
    ..._customStudyUps,
  ];
}

bool isBuiltInStudyUp(int mid) => builtInStudyUps.any((up) => up.mid == mid);

/// 按 UID 添加一位老师。内置 UID 只负责取消隐藏，自定义条目去重后追加。
Future<bool> addStudyUp(StudyUp up) async {
  _ensureStudyUpStoreLoaded();
  if (builtInStudyUps.any((e) => e.mid == up.mid)) {
    _hiddenStudyUpMids.remove(up.mid);
  } else {
    if (_customStudyUps.any((e) => e.mid == up.mid)) return false;
    _customStudyUps.add(up);
  }
  await _persistStudyUps();
  return true;
}

/// 移除一位老师。内置老师通过隐藏实现，可恢复默认。
Future<void> removeStudyUp(int mid) async {
  _ensureStudyUpStoreLoaded();
  if (builtInStudyUps.any((e) => e.mid == mid)) {
    _hiddenStudyUpMids.add(mid);
  } else {
    _customStudyUps.removeWhere((e) => e.mid == mid);
  }
  await _persistStudyUps();
}

/// 恢复默认：显示全部内置老师并清空自定义老师。
Future<void> restoreDefaultStudyUps() async {
  _ensureStudyUpStoreLoaded();
  _hiddenStudyUpMids.clear();
  _customStudyUps.clear();
  await _persistStudyUps();
}

const List<StudyUp> sleepUps = [
  StudyUp(
    mid: 72270557,
    name: '芳斯塔芙',
    subject: '科普 · 助眠',
    avatar: 'https://i2.hdslb.com/bfs/face/b6c4669d05df92eb45a410ba1ceb1bba34873f1e.jpg',
    fans: '505万',
  ),
  StudyUp(
    mid: 35868098,
    name: '长河劫',
    subject: '科技史 · 助眠',
    avatar: 'https://i2.hdslb.com/bfs/face/e9bb17954ce1622b357cba730ed09b5bdc56dcf6.jpg',
    fans: '44.7万',
  ),
  StudyUp(
    mid: 8019404,
    name: '喵工智能KONG',
    subject: 'AI · 助眠',
    avatar: 'https://i2.hdslb.com/bfs/face/d3f0c159c976a46ce8379c532055c30c1c97159c.jpg',
    fans: '9.4万',
  ),
];

List<StudyUp> get allStudyUps => [...studyUps, ...sleepUps];

StudyUp? studyUpOf(int? mid) {
  if (mid == null) return null;
  for (final up in studyUps) {
    if (up.mid == mid) return up;
  }
  return null;
}

StudyUp? sleepUpOf(int? mid) {
  if (mid == null) return null;
  for (final up in sleepUps) {
    if (up.mid == mid) return up;
  }
  return null;
}
