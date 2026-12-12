import 'package:PiliPlus/common/widgets/image/network_img_layer.dart';
import 'package:PiliPlus/models/common/image_type.dart';
import 'package:PiliPlus/models/common/study_up.dart';
import 'package:PiliPlus/models_new/space/space_archive/item.dart';
import 'package:PiliPlus/pages/study/controller.dart';
import 'package:PiliPlus/services/focus_mode.dart';
import 'package:PiliPlus/utils/extension/get_ext.dart';
import 'package:PiliPlus/utils/num_utils.dart';
import 'package:PiliPlus/utils/page_utils.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// 网课页：固定的几位 UP 主 + 他们最近的投稿。
class StudyPage extends StatefulWidget {
  const StudyPage({super.key});

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  final _controller = Get.putOrFind(StudyController.new);

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return RefreshIndicator(
      onRefresh: () async {
        for (final up in studyUps) {
          await _controller.load(up, refresh: true);
        }
      },
      child: ListView(
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          top: 10,
          bottom: 100 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          _buildHeader(colorScheme),
          for (final up in studyUps) _buildSection(up, colorScheme),
        ],
      ),
    );
  }

  Widget _buildHeader(ColorScheme colorScheme) {
    return Obx(() {
      final focusing = FocusMode.instance.isActive.value;
      return Row(
        children: [
          Text(
            '网课',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const Spacer(),
          if (focusing)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '专注中 ${FocusMode.instance.windowText}',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildSection(StudyUp up, ColorScheme colorScheme) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NetworkImgLayer(
                src: up.avatar,
                width: 42,
                height: 42,
                type: ImageType.avatar,
                borderRadius: BorderRadius.circular(21),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      up.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${up.subject} · ${up.fans}粉丝',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Get.toNamed('/member?mid=${up.mid}'),
                child: const Text('主页', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Obx(() {
            final items = _controller.itemsOf(up.mid);
            final loading = _controller.loadingOf(up.mid);
            final error = _controller.errorOf(up.mid);
            if (items.isEmpty) {
              if (loading.value) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        error.value ?? '暂无投稿',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.outline,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _controller.load(up, refresh: true),
                      child: const Text('重试', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              );
            }
            return Column(
              children: [
                for (final item in items.take(6))
                  _buildVideoTile(item, colorScheme),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildVideoTile(SpaceArchiveItem item, ColorScheme colorScheme) {
    final cid = item.cid;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: cid == null || item.bvid == null
          ? null
          : () => PageUtils.toVideoPage(bvid: item.bvid, cid: cid),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                children: [
                  NetworkImgLayer(
                    src: item.cover,
                    width: 118,
                    height: 66,
                    type: ImageType.def,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  if (item.duration > 0)
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _fmtDuration(item.duration),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${NumUtils.numFormat(item.stat.view)} 播放',
                    style: TextStyle(fontSize: 11, color: colorScheme.outline),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _fmtDuration(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }
}

/// 专注模式下单独使用的整页容器（无底部导航）。
class FocusStudyPage extends StatelessWidget {
  const FocusStudyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: StudyPage(),
        ),
      ),
    );
  }
}
