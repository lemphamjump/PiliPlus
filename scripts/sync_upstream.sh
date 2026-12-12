#!/usr/bin/env bash
# 把上游 bggRGjQaUbCoE/PiliPlus 的更新合并进本定制分支。
# 用法: bash scripts/sync_upstream.sh [上游仓库地址]
set -euo pipefail

REMOTE="${1:-https://github.com/bggRGjQaUbCoE/PiliPlus.git}"

if git remote get-url upstream >/dev/null 2>&1; then
  git remote set-url upstream "$REMOTE"
else
  git remote add upstream "$REMOTE"
fi

git fetch upstream main
git checkout custom
echo "开始合并上游 main..."
if git merge --no-edit upstream/main; then
  echo "合并完成，无冲突。"
else
  echo "有冲突，冲突文件只可能是这些定制文件："
  git diff --name-only --diff-filter=U
  cat <<'MSG'

处理办法：
  1. 打开冲突文件，保留定制逻辑（去推荐流/网课页/专注模式），
     把上游新增的其它改动并进来；
  2. git add <文件> && git commit
  3. 推送：git push fork HEAD:custom
  4. 到 fork 的 Actions 页面跑 Build Custom APK
MSG
  exit 1
fi
