#!/usr/bin/env bash
# 薄荷输入法（oh-my-rime）+ 五笔98 个人配置 · 一键安装 / 更新
# 用法：
#   bash install.sh              # 全新机器：装鼠须管 → 装薄荷本体 → 覆盖个人配置 → 构建重启
#   bash install.sh --config-only # 已经装过薄荷，只更新个人配置
# 或者零登录（不需要 GitHub 账号）：
#   curl -fsSL https://raw.githubusercontent.com/sandyplus/rime-config/main/install.sh | bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RIME="$HOME/Library/Rime"
SQUIRREL="/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel"
CONFIG_ONLY=0
[[ "${1:-}" == "--config-only" ]] && CONFIG_ONLY=1

# ---- 由 curl 管道调用时，先把自己 clone 下来再重跑 ----
if [[ ! -f "$REPO/default.yaml" ]]; then
  echo "==> 未在仓库目录中运行，先克隆配置"
  tmp="$HOME/.cache/rime-config"
  mkdir -p "$(dirname "$tmp")"
  rm -rf "$tmp"
  git clone --depth 1 https://github.com/sandyplus/rime-config.git "$tmp"
  exec bash "$tmp/install.sh" "$@"
fi

if [[ "$(uname)" != "Darwin" ]]; then
  echo "✗ 此脚本仅适用于 macOS。Windows（小狼毫）请见 README.md。"
  exit 1
fi

# ---- 1. 鼠须管本体 ----
if [[ $CONFIG_ONLY -eq 0 && ! -d "/Library/Input Methods/Squirrel.app" ]]; then
  echo "==> 安装鼠须管 Squirrel（需要管理员密码）"
  if command -v brew >/dev/null 2>&1; then
    brew install --cask squirrel
  else
    echo "✗ 没有 Homebrew，请手动安装：https://rime.im/download/"; exit 1
  fi
fi

# ---- 2. 薄荷本体（个人配置依赖它的 schema / lua / 词库）----
if [[ $CONFIG_ONLY -eq 0 && ! -f "$RIME/rime_mint.schema.yaml" ]]; then
  echo "==> 下载薄荷本体 oh-my-rime"
  if ! curl -fsSL --max-time 300 \
      "https://cnb.cool/Mintimate/rime/oh-my-rime/-/releases/download/latest/oh-my-rime.zip" \
      -o /tmp/omr.zip; then
    echo "    国内镜像失败，改用 GitHub（需要代理时先 export CURL_PROXY=http://127.0.0.1:7897）"
    if [[ -n "${CURL_PROXY:-}" ]]; then
      curl -fSL --max-time 300 -x "$CURL_PROXY" \
        "https://codeload.github.com/Mintimate/oh-my-rime/tar.gz/refs/heads/main" -o /tmp/omr.tgz
    else
      curl -fSL --max-time 300 \
        "https://codeload.github.com/Mintimate/oh-my-rime/tar.gz/refs/heads/main" -o /tmp/omr.tgz
    fi
    mkdir -p /tmp/omr && tar -xzf /tmp/omr.tgz -C /tmp/omr
  fi
  mkdir -p "$RIME"
  if [[ -f /tmp/omr.zip ]]; then
    unzip -q -o /tmp/omr.zip -d /tmp/omr_unzip
    src="$(dirname "$(find /tmp/omr_unzip -maxdepth 3 -name 'default.yaml' -print -quit)")"
  else
    src="/tmp/omr/oh-my-rime-main"
  fi
  [[ -d "$src" ]] || { echo "✗ 薄荷本体解包失败，请手动安装：https://github.com/Mintimate/oh-my-rime"; exit 1; }
  rsync -a --exclude '.git' --exclude '.github' --exclude 'preview' \
        --exclude 'demo.webp' --exclude 'README*' --exclude 'LICENSE' "$src/" "$RIME/"
fi

# ---- 3. 备份现有配置 ----
if [[ -d "$RIME" ]]; then
  bak="$HOME/Rime_backup_$(date +%Y%m%d_%H%M%S).tar.gz"
  tar -czf "$bak" -C "$HOME/Library" --exclude 'Rime/build' Rime 2>/dev/null || true
  echo "==> 已备份到 $bak"
fi

# ---- 4. 覆盖个人配置 ----
echo "==> 写入个人配置"
mkdir -p "$RIME/dicts"
rsync -a \
  "$REPO/default.yaml" \
  "$REPO/default.custom.yaml" \
  "$REPO/wubi98_mint.custom.yaml" \
  "$REPO/wubi98_mint.dict.yaml" \
  "$REPO/squirrel.yaml" \
  "$RIME/"
rsync -a "$REPO/dicts/wubi98_words.dict.yaml" "$RIME/dicts/"
mkdir -p "$HOME/.local/bin"
install -m 755 "$REPO/wubi" "$HOME/.local/bin/wubi"

# 无界面候选查询器（可选：编译失败时 wubi rank 会退回读词库推算，不影响调序）
if [[ -f "$REPO/tools/rimeq.c" ]] && command -v clang >/dev/null 2>&1; then
  FW="/Library/Input Methods/Squirrel.app/Contents/Frameworks"
  if clang -I"$REPO/tools" "$REPO/tools/rimeq.c" -o "$HOME/.local/bin/rimeq" \
       -L"$FW" -lrime.1 -Wl,-rpath,"$FW" 2>/dev/null; then
    echo "==> 已编译无界面查询器 rimeq"
  else
    echo "==> rimeq 编译失败（librime 版本不匹配？），wubi rank 将退回词库推算"
  fi
fi

# ---- 5. 构建（必须在 ~/Library/Rime 作为工作目录）----
echo "==> 重建词库（约 40–90 秒）"
cd "$RIME" && "$SQUIRREL" --build 2>&1 | tail -3 || true

# ---- 6. 重启（killall 无效，必须 --quit）----
echo "==> 重启输入法"
"$SQUIRREL" --quit || true
sleep 2
open "/Library/Input Methods/Squirrel.app"
sleep 2

# ---- 7. 自检 ----
echo "==> 自检"
SCH="$RIME/build/wubi98_mint.schema.yaml"
if grep -q "max_code_length: 4" "$SCH"; then echo "  ✓ 四码自动上屏"; fi
if grep -q "enable_user_dict: true" "$SCH"; then echo "  ✓ 边用边学已开"; fi
if grep -q 'a-z\]{1,2}' "$SCH"; then echo "  ✓ 一二级简码不参与学习"; fi
if ! grep -q "period, send: Page_Down" "$SCH"; then echo "  ✓ 句号不再翻页"; fi
if awk -F'\t' '$1=="在" && $2=="d" && $3=="6000"{f=1} END{exit !f}' "$RIME/dicts/wubi98_words.dict.yaml"; then
  echo "  ✓ 一级简码权重 6000 就位"
fi

cat <<'TIP'

完成。去系统设置 > 键盘 > 输入源 里添加「鼠须管」，切到「五笔98-五笔小筑」。
测试：d→在  e→有  m→同  n→民  c→以；yypv。→ 方案；qghn→钙  yygy→文。

要调某个词的顺序（会把该词置顶并自动验证）：
  wubi rank <码>          看当前候选
  wubi top <词> <码>      置顶到第一位
  wubi rollback --list    查看可用基线

TIP
