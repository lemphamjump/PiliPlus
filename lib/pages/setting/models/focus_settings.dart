import 'package:PiliPlus/pages/setting/models/model.dart';
import 'package:PiliPlus/services/focus_mode.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:material_ui/material_ui.dart';

List<SettingsModel> get focusSettings => [
  SwitchModel(
    title: '强专注模式',
    subtitle: '开启后，设定时段内只能浏览「网课」页',
    leading: const Icon(Icons.timer_outlined),
    setKey: SettingBoxKey.focusEnabled,
    defaultVal: false,
    onChanged: (_) => FocusMode.instance.refresh(),
  ),
  NormalModel(
    title: '开始时间',
    getSubtitle: () => FocusMode.formatMinute(Pref.focusStartMinute),
    leading: const Icon(Icons.play_circle_outline),
    onTap: (context, setState) => _pickTime(context, setState, true),
  ),
  NormalModel(
    title: '结束时间',
    getSubtitle: () => FocusMode.formatMinute(Pref.focusEndMinute),
    leading: const Icon(Icons.stop_circle_outlined),
    onTap: (context, setState) => _pickTime(context, setState, false),
  ),
  const NormalModel(
    title: '说明',
    subtitle: '时段支持跨零点；专注期间主页会被网课页接管，已打开的视频/搜索页会自动关闭',
    leading: Icon(Icons.info_outline),
  ),
];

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
