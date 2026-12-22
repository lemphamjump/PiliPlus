import 'package:PiliPlus/pages/setting/models/model.dart';
import 'package:PiliPlus/pages/study/manage.dart';
import 'package:PiliPlus/services/focus_mode.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

List<SettingsModel> get focusSettings {
  final locked = FocusMode.instance.isActive.value;
  return [
    SwitchModel(
      title: '强专注模式',
      subtitle: '设定时段内看普通视频要消耗网课换来的额度',
      leading: const Icon(Icons.timer_outlined),
      setKey: SettingBoxKey.focusEnabled,
      defaultVal: false,
      onChanged: (_) => FocusMode.instance.refresh(),
      enabled: !locked,
    ),
    NormalModel(
      title: '管理网课老师',
      subtitle: '按 UID 增删老师和学科（专注时段内不可修改）',
      leading: const Icon(Icons.groups_outlined),
      enabled: !locked,
      onTap: (context, setState) => Get.to(const StudyUpManagePage()),
    ),
    NormalModel(
      title: '开始时间',
      getSubtitle: () => FocusMode.formatMinute(Pref.focusStartMinute),
      leading: const Icon(Icons.play_circle_outline),
      onTap: (context, setState) => _pickTime(context, setState, true),
      enabled: !locked,
    ),
    NormalModel(
      title: '结束时间',
      getSubtitle: () => FocusMode.formatMinute(Pref.focusEndMinute),
      leading: const Icon(Icons.stop_circle_outlined),
      onTap: (context, setState) => _pickTime(context, setState, false),
      enabled: !locked,
    ),
    const NormalModel(
      title: '说明',
      subtitle: '5 分钟网课 = 1 分钟普通视频；申请休息按分钟扣额度，额度不足不能休息；每天 4 点清零；可预支 15 分钟；0–10 点加助眠内容；时间以网络时间为准；专注时段内（含休息）不可修改设置',
      leading: Icon(Icons.info_outline),
    ),
  ];
}

Future<void> _pickTime(
  BuildContext context,
  VoidCallback setState,
  bool isStart,
) async {
  final current = isStart ? Pref.focusStartMinute : Pref.focusEndMinute;
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
  );
  if (picked == null) return;
  await GStorage.setting.put(
    isStart ? SettingBoxKey.focusStartMinute : SettingBoxKey.focusEndMinute,
    picked.hour * 60 + picked.minute,
  );
  setState();
  FocusMode.instance.refresh();
}
