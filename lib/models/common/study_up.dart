/// 网课页固定的 UP 主白名单。
///
/// 账号均已人工核验（2026-12）：粉丝过万、近期有正常更新、无同名冒充号。
/// 如需增删，改这里即可，网课页与专注模式会同步生效。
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
}

const List<StudyUp> studyUps = [
  StudyUp(
    mid: 14229967,
    name: '一数',
    subject: '高中数学',
    avatar:
        'https://i1.hdslb.com/bfs/face/812281bada7d323c23c6e1e2e92749bd29b7d7c6.jpg',
    fans: '2718.7万',
  ),
  StudyUp(
    mid: 2918884,
    name: 'ToMath小火车',
    subject: '高中数学',
    avatar:
        'https://i1.hdslb.com/bfs/face/49c1c9774588cdd8b521f887e7fc938c46d713bf.jpg',
    fans: '40.2万',
  ),
  StudyUp(
    mid: 1956704656,
    name: '橘子zhen好吃',
    subject: '高考数学',
    avatar:
        'https://i1.hdslb.com/bfs/face/ced5cbcb91877f9d9b23830f24de835c670414af.jpg',
    fans: '52.5万',
  ),
  StudyUp(
    mid: 530861196,
    name: '赫敏的小哆啦',
    subject: '高考物理',
    avatar:
        'https://i0.hdslb.com/bfs/face/8a08360b77e28c6cfc9d9d4beb873e9e2fc3bf5a.jpg',
    fans: '3.9万',
  ),
  StudyUp(
    mid: 2093318319,
    name: '追梦bio',
    subject: '高考生物',
    avatar:
        'https://i0.hdslb.com/bfs/face/6dc05c8992fd2baacc5705c9a21c967d7efaf5c4.jpg',
    fans: '4.1万',
  ),
  StudyUp(
    mid: 23630128,
    name: 'HuangFuRen',
    subject: '高考物理',
    avatar:
        'https://i1.hdslb.com/bfs/face/ee9f604b328f538da350b939e41c80b6240ff1ec.png',
    fans: '1299万',
  ),
  StudyUp(
    mid: 3493265319922503,
    name: 'illusiondreams',
    subject: '高考英语',
    avatar:
        'https://i0.hdslb.com/bfs/face/6364b7f4bbb27d56dd3e14db6326f88c56520376.jpg',
    fans: '6.2万',
  ),
];

const List<StudyUp> sleepUps = [
  StudyUp(
    mid: 72270557,
    name: '芳斯塔芙',
    subject: '科普 · 助眠',
    avatar:
        'https://i2.hdslb.com/bfs/face/b6c4669d05df92eb45a410ba1ceb1bba34873f1e.jpg',
    fans: '505万',
  ),
  StudyUp(
    mid: 35868098,
    name: '长河劫',
    subject: '科技史 · 助眠',
    avatar:
        'https://i2.hdslb.com/bfs/face/e9bb17954ce1622b357cba730ed09b5bdc56dcf6.jpg',
    fans: '44.7万',
  ),
  StudyUp(
    mid: 8019404,
    name: '喵工智能KONG',
    subject: 'AI · 助眠',
    avatar:
        'https://i2.hdslb.com/bfs/face/d3f0c159c976a46ce8379c532055c30c1c97159c.jpg',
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
