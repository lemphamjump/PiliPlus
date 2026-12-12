# 定制改动说明（去推荐流版）

基线：bggRGjQaUbCoE/PiliPlus main（2.2.1+1，Flutter 3.47.9）

## 已改

| 文件 | 改动 |
| --- | --- |
| lib/pages/home/view.dart | 首页去掉 TabBar/TabBarView/推荐列表，只保留顶栏搜索栏、消息、头像 |
| lib/pages/home/controller.dart | 关闭搜索热词拉取；刷新/吸顶方法改空实现，避免 RcmdController 未注册崩溃 |
| lib/pages/main/controller.dart | 底部导航过滤掉「动态」 |
| lib/pages/search/view.dart | 搜索页清空「大家都在搜 / 搜索发现 / 历史」，只留搜索框 |
| lib/pages/video/view.dart | 播完「自动连播相关视频」按暂停处理 |
| lib/utils/storage_pref.dart | showRelatedVideo 固定 false（播放页相关视频、简介内推荐、连播取流全部失效） |
| lib/pages/setting/models/play_settings.dart | 移除「视频页显示相关视频」开关；播放顺序列表去掉连播推荐 |
| lib/pages/setting/models/extra_settings.dart | 移除「大家都在搜 / 搜索发现 / 搜索默认词」开关 |
| lib/pages/setting/models/style_settings.dart | 移除「首页标签页」编辑；默认启动页排除「动态」 |
| .github/workflows/build-custom-apk.yml | 新增手动触发的 arm64 APK 构建 |

## 保留（未删）

- 稍后再看、收藏、历史、订阅：属于用户自己的内容列表，不是推荐流
- 评论、弹幕、投屏、下载、直播房间页：与推荐无关
- 搜索结果页、番剧/影视详情：属正常搜索与内容页

## 构建

GitHub Actions → Build Custom APK → Run workflow，产物为 arm64 debug 签名 APK。
本地手机端无法编译（Flutter 无 linux-arm64 官方 SDK）。

## 新增：网课页 + 强专注模式

| 文件 | 说明 |
| --- | --- |
| lib/models/common/study_up.dart | 四位 UP 主白名单（已核验：粉丝过万、近期正常更新） |
| lib/pages/study/controller.dart | 拉取每位 UP 最近投稿（MemberHttp.spaceArchive） |
| lib/pages/study/view.dart | 网课页：每人一张卡片 + 最近 6 条视频，可下拉刷新 |
| lib/services/focus_mode.dart | 专注时段判定（支持跨零点）、20 秒轮询、进入时清空页面栈 |
| lib/pages/setting/models/focus_settings.dart | 开关 + 开始/结束时间选择 |
| lib/models/common/nav_bar_config.dart | 底部导航新增「网课」 |
| lib/pages/main/view.dart | 专注时段内用网课页接管整页，隐藏导航 |

UP 主：ToMath小火车(2918884)、橘子zhen好吃(1956704656)、赫敏的小哆啦(530861196)、追梦bio(2093318319)。
