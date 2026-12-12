# 跟上上游同步

本仓库的 `custom` 分支建立在官方 `Release 2.2.1`（提交 217fb54）之上，
只有一次定制提交，所以可以直接 merge / rebase 上游，不需要重新打补丁。

## 一次性准备

```bash
git remote add upstream https://github.com/bggRGjQaUbCoE/PiliPlus.git
git remote -v        # 应能看到 origin(你的fork) 和 upstream(官方)
```

## 每次上游发版

```bash
bash scripts/sync_upstream.sh
# 或者手动：
# git fetch upstream main
# git checkout custom
# git merge upstream/main
```

没冲突就直接 `git push fork custom`。

有冲突时，冲突只会出现在下面这些定制文件里：

```
lib/models/common/nav_bar_config.dart
lib/models/common/setting_type.dart
lib/models/common/study_up.dart
lib/pages/home/controller.dart
lib/pages/home/view.dart
lib/pages/main/controller.dart
lib/pages/main/view.dart
lib/pages/search/view.dart
lib/pages/setting/models/{extra,play,style,focus}_settings.dart
lib/pages/setting/view.dart
lib/pages/settings_search/view.dart
lib/pages/study/*
lib/pages/video/view.dart
lib/services/focus_mode.dart
lib/utils/storage_key.dart
lib/utils/storage_pref.dart
.github/workflows/build-custom-apk.yml
CHANGES.md
```

原则：保留「去推荐 + 网课页 + 专注模式」，其余跟随上游。

## 推代码并构建

```bash
git push fork HEAD:custom
# 然后 fork 的 Actions → Build Custom APK → Run workflow
```

## 兜底

万一合并彻底乱掉，可以把当前定制改动当成一个补丁重新贴到新版本上：

```bash
git show b01f4be > /tmp/custom.patch
git checkout -b custom-new upstream/main
git apply --3way /tmp/custom.patch
```

分支 `custom-legacy` 是最早那版没有上游历史的提交，仅作备份，可删。
