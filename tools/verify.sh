#!/usr/bin/env bash
# 无界面验证 Rime 候选／上屏结果：不开窗口、不模拟系统按键、不抢用户焦点。
# 用法: bash verify.sh yygy yngk "i;" "yypv."
# 参数原样传给 librime：空格选1、; 选2、' 选3、四码自动上屏、标点顶字都能测。
set -uo pipefail

RIME="$HOME/Library/Rime"
FW="/Library/Input Methods/Squirrel.app/Contents/Frameworks"
BIN="$HOME/.local/bin/rimeq"
SKDIR="$(cd "$(dirname "$BASH_SOURCE")" && pwd)"
UDIR="${TMPDIR:-/tmp}/rimeq-user"

[ $# -eq 0 ] && { echo "用法: bash verify.sh <码> [码...]"; exit 2; }

# 只读借用已构建的 build 目录 + lua 脚本，绝不写真实用户目录
mkdir -p "$UDIR"
ln -sfn "$RIME/build" "$UDIR/build"
ln -sfn "$RIME/lua" "$UDIR/lua"
ln -sfn "$RIME/rime.lua" "$UDIR/rime.lua"
for f in installation.yaml user.yaml; do
  [ -f "$RIME/$f" ] && [ ! -e "$UDIR/$f" ] && cp -n "$RIME/$f" "$UDIR/$f"
done

# 二进制缺失或比源码旧则重新编译
if [ ! -x "$BIN" ] || [ "$SKDIR/rimeq.c" -nt "$BIN" ]; then
  HDR="$SKDIR"
  if [ ! -f "$HDR/rime_api.h" ]; then
    HDR="$(mktemp -d)"
    curl -fsSL --max-time 40 -x http://127.0.0.1:7897 \
      "https://raw.githubusercontent.com/rime/librime/1.16.0/src/rime_api.h" \
      -o "$HDR/rime_api.h" || { echo "下载 rime_api.h 失败"; exit 1; }
  fi
  clang -I"$HDR" "$SKDIR/rimeq.c" -o "$BIN" -L"$FW" -lrime.1 -Wl,-rpath,"$FW" \
    || { echo "编译失败"; exit 1; }
fi

RIMEQ_USER_DIR="$UDIR" "$BIN" "$@" 2>/dev/null
