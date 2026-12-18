#!/bin/bash
# 定时把 origin/main 快进到本地 ~/.kiro，让另一台 Mac / 别的会话推上去的规则在新会话里就能加载到。
#
# 背景（2026-12-17）：别的会话上午把「ego 新空间的 p1 不能用」写进 steering 并推到 origin，
# 这台 Mac 没 pull，下午新会话加载的还是旧规则，又踩了一次同样的坑。
#
# 约束（见 steering/config-sync.md）：
#   - 只做 fetch + merge --ff-only，不 rebase、不 stash、不 reset，不会丢本地改动
#   - 本地 main 有未推的提交或已分叉：快进失败，只记日志，交给手动处理
#   - 工作区有未提交改动且和远端改了同一个文件：git 会拒绝，只记日志
#   - 当前不在 main 分支上就什么都不做
# 由 ~/Library/LaunchAgents/com.john.kiro-config-pull.plist 每 30 分钟和登录时触发。
set -u
cd "$HOME/.kiro" || exit 0
LOG=/tmp/kiro-config-pull.log
{
  branch=$(git branch --show-current)
  if [ "$branch" != "main" ]; then
    echo "$(date '+%F %T') 当前分支是 ${branch:-detached}，跳过"
    exit 0
  fi
  git fetch -q origin main || { echo "$(date '+%F %T') fetch 失败"; exit 0; }
  behind=$(git rev-list --count main..origin/main)
  if [ "${behind:-0}" -eq 0 ]; then
    exit 0
  fi
  if git merge -q --ff-only origin/main; then
    echo "$(date '+%F %T') 已快进 $behind 个提交到 $(git rev-parse --short HEAD)"
  else
    echo "$(date '+%F %T') 快进失败（本地有未推提交、已分叉或未提交改动冲突），需要手动处理"
  fi
} >> "$LOG" 2>&1
exit 0
