#!/bin/bash
# 性能基准测试脚本

set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_DIR=$(cd "$SCRIPT_DIR/.." && pwd)

# 毫秒时间戳（macOS 的 date 不支持 %N，用系统自带 perl 保证可移植）
now_ms() { perl -MTime::HiRes=time -e 'printf "%.0f\n", time*1000'; }

echo "========================================"
echo "  Dotfiles 性能基准测试"
echo "========================================"
echo ""

# Zsh 启动时间测试
echo "Zsh 启动时间测试 (10次平均):"
echo "----------------------------------------"

zsh_times=()
for _ in $(seq 1 10); do
    start=$(now_ms)
    zsh -i -c exit 2>/dev/null || true
    end=$(now_ms)
    zsh_times+=($(( end - start )))
done

sum=0
for t in "${zsh_times[@]}"; do
    sum=$((sum + t))
done
avg_zsh=$((sum / ${#zsh_times[@]}))

echo "平均启动时间: ${avg_zsh}ms"

if [ "$avg_zsh" -lt 300 ]; then
    echo -e "${GREEN}✓ 优秀 (< 300ms)${NC}"
elif [ "$avg_zsh" -lt 500 ]; then
    echo -e "${YELLOW}⚠ 良好 (300-500ms)${NC}"
else
    echo -e "${RED}✗ 需要优化 (> 500ms)${NC}"
    echo "建议: 运行 'make clean_zinit_cache' 清理缓存"
fi

echo ""

# Vim 启动时间测试
echo "Vim 启动时间测试:"
echo "----------------------------------------"

vim_log=$(mktemp /tmp/vim_startup.XXXXXX.log)
# -N: nocompatible（-es 会强制 compatible，导致字典续行报 E723）
# -i NONE: 不读写 viminfo，避免无写权限时报 E138 并以非 0 退出
vim -N -es -i NONE --startuptime "$vim_log" -c 'qa!' </dev/null 2>/dev/null || true

total_time=$(awk 'NF && $1 ~ /^[0-9]/ {t=$1} END{print t+0}' "$vim_log")
total_time=${total_time:-0}
echo "总启动时间: ${total_time}ms"

if awk -v t="$total_time" 'BEGIN{exit !(t<200)}'; then
    echo -e "${GREEN}✓ 优秀 (< 200ms)${NC}"
elif awk -v t="$total_time" 'BEGIN{exit !(t<400)}'; then
    echo -e "${YELLOW}⚠ 良好 (200-400ms)${NC}"
else
    echo -e "${RED}✗ 需要优化 (> 400ms)${NC}"
    echo "建议: 使用 'lvim' 或检查插件加载"
fi

# 显示最慢的 5 个插件
echo ""
echo "最慢的 5 个插件/配置:"
grep "sourcing" "$vim_log" | sort -k1 -n -r | head -5 | while read -r line; do
    time=$(echo "$line" | awk '{print $1}' | tr -d ':')
    file=$(echo "$line" | awk '{print $NF}')
    echo "  ${time}ms - $(basename "$file")"
done

rm -f "$vim_log"

echo ""

# 磁盘使用情况
echo "配置文件磁盘使用:"
echo "----------------------------------------"

dotfiles_size=$(du -sh "$REPO_DIR" 2>/dev/null | awk '{print $1}' || echo "N/A")
vim_plugins_size=$(du -sh "$HOME/.vim/plugged" 2>/dev/null | awk '{print $1}' || echo "0B")
zinit_size=$(du -sh "$HOME/.local/share/zinit" 2>/dev/null | awk '{print $1}' || echo "0B")

echo "Dotfiles 仓库: $dotfiles_size"
echo "Vim 插件: $vim_plugins_size"
echo "Zinit 插件: $zinit_size"

echo ""
echo "========================================"
echo "测试完成！"
echo ""
echo "性能建议:"
echo "- Zsh 启动时间目标: < 300ms"
echo "- Vim 启动时间目标: < 200ms"
echo "- 如果超过目标，运行 'make clean_zinit_cache'"
echo "========================================"
