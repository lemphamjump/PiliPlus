import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/http/member.dart';
import 'package:PiliPlus/models/common/image_type.dart';
import 'package:PiliPlus/models/common/study_up.dart';
import 'package:PiliPlus/pages/study/controller.dart';
import 'package:PiliPlus/services/focus_mode.dart';
import 'package:PiliPlus/utils/num_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// 按 UID 管理网课老师：仅在非专注时段（未锁定）可操作。
class StudyUpManagePage extends StatefulWidget {
  const StudyUpManagePage({super.key});

  @override
  State<StudyUpManagePage> createState() => _StudyUpManagePageState();
}

class _StudyUpManagePageState extends State<StudyUpManagePage> {
  final _midController = TextEditingController();
  final _subjectController = TextEditingController();
  bool _adding = false;

  @override
  void dispose() {
    _midController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  static String _avatarOf(String? face) {
    if (face == null || face.isEmpty) return '';
    return face.startsWith('//') ? 'https:$face' : face;
  }

  void _syncStudyPage() {
    if (Get.isRegistered<StudyController>()) {
      Get.find<StudyController>().sync();
    }
  }

  Future<void> _add() async {
    final mid = int.tryParse(_midController.text.trim());
    if (mid == null || mid <= 0) {
      SmartDialog.showToast('请输入正确的 UP 主 UID（纯数字）');
      return;
    }
    if (studyUpOf(mid) != null) {
      SmartDialog.showToast('该老师已在列表中');
      return;
    }
    setState(() => _adding = true);
    try {
      final res = await MemberHttp.memberCardInfo(mid: mid);
      switch (res) {
        case Success(:final response):
          final card = response.card;
          final name = card?.name;
          if (card == null || name == null || name.isEmpty) {
            SmartDialog.showToast('未找到该 UID 对应的 UP 主');
            return;
          }
          final subject = _subjectController.text.trim();
          final added = await addStudyUp(
            StudyUp(
              mid: mid,
              name: name,
              subject: subject.isEmpty ? '网课' : subject,
              avatar: _avatarOf(card.face),
              fans: NumUtils.numFormat(response.follower ?? 0),
            ),
          );
          if (!added) {
            SmartDialog.showToast('该老师已在列表中');
            return;
          }
          _midController.clear();
          _subjectController.clear();
          if (mounted) FocusScope.of(context).unfocus();
          _syncStudyPage();
          SmartDialog.showToast('已添加：$name');
        case Error(:final errMsg):
          SmartDialog.showToast('查询失败：$errMsg');
        case Loading():
          break;
      }
    } catch (_) {
      SmartDialog.showToast('查询失败，请检查网络后重试');
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _remove(StudyUp up) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('移除老师'),
        content: Text(
          isBuiltInStudyUp(up.mid)
              ? '将「${up.name}」从网课页隐藏，可稍后点「恢复默认」找回。'
              : '将移除自定义老师「${up.name}」。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('移除'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await removeStudyUp(up.mid);
    _syncStudyPage();
    if (mounted) setState(() {});
    SmartDialog.showToast('已移除：${up.name}');
  }

  Future<void> _restore() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('恢复默认老师'),
        content: const Text('将恢复全部内置老师，并清空所有自定义老师。确定吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('恢复默认'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await restoreDefaultStudyUps();
    _syncStudyPage();
    if (mounted) setState(() {});
    SmartDialog.showToast('已恢复默认老师');
  }

  @override
  Widget build(BuildContext context) {
    final focus = FocusMode.instance;
    final colorScheme = ColorScheme.of(context);
    return Obx(() {
      if (focus.isActive.value) {
        return Scaffold(
          appBar: AppBar(title: const Text('管理网课老师')),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                '专注时段内（含休息）不可管理老师，\n请在非专注时段再试。',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }
      final list = studyUps;
      return Scaffold(
        appBar: AppBar(
          title: const Text('管理网课老师'),
          actions: [
            TextButton(
              onPressed: list.isEmpty ? null : _restore,
              child: const Text('恢复默认'),
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            12,
            10,
            12,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            Text(
              '输入 B 站 UP 主 UID（纯数字）即可添加到网课页；添加后专注模式也会把 TA 的投稿视为网课。',
              style: TextStyle(fontSize: 12, color: colorScheme.outline),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _midController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'UP 主 UID',
                hintText: '例如 14229967',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subjectController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _add(),
              decoration: const InputDecoration(
                labelText: '学科（可选）',
                hintText: '默认「网课」',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _adding ? null : _add,
                icon: _adding
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add_alt_1),
                label: const Text('查询并添加'),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '老师列表（${list.length}）',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  '暂无老师，可在上方按 UID 添加，或点「恢复默认」。',
                  style: TextStyle(fontSize: 12, color: colorScheme.outline),
                ),
              )
            else
              for (final up in list) _buildTile(up, colorScheme),
          ],
        ),
      );
    });
  }

  Widget _buildTile(StudyUp up, ColorScheme colorScheme) {
    final builtIn = isBuiltInStudyUp(up.mid);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          NetworkImgLayer(
            src: up.avatar,
            width: 40,
            height: 40,
            type: ImageType.avatar,
            borderRadius: BorderRadius.circular(20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        up.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        builtIn ? '内置' : '自定义',
                        style: TextStyle(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${up.subject} · ${up.fans}粉丝 · UID ${up.mid}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: colorScheme.outline),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: '移除',
            onPressed: () => _remove(up),
            icon: Icon(Icons.delete_outline, color: colorScheme.error),
          ),
        ],
      ),
    );
  }
}
