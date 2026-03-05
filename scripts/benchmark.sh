#!/bin/bash
# 性能基准测试脚本

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo "========================================"
echo "  Dotfiles 性能基准测试"
echo "========================================"
echo ""

# Zsh 启动时间测试
echo "Zsh 启动时间测试 (10次平均):"
echo "----------------------------------------"

total=0
for i in {1..10}; do
    time_ms=$(zsh -i -c exit 2>&1 | grep real | awk '{print $2}' | sed 's/[^0-9.]//g')
    if [ -z "$time_ms" ]; then
        # 如果 time 格式不同，使用 TIMEFORMAT
        time_ms=$( (time zsh -i -c exit) 2>&1 | grep real | awk '{print $2}')
    fi
done

# 使用更可靠的方法
zsh_times=()
for i in {1..10}; do
    start=$(date +%s%N)
    zsh -i -c exit 2>/dev/null
    end=$(date +%s%N)
    elapsed=$(( (end - start) / 1000000 ))
    zsh_times+=($elapsed)
done

# 计算平均值
sum=0
for t in "${zsh_times[@]}"; do
    sum=$((sum + t))
done
avg_zsh=$((sum / 10))

echo "平均启动时间: ${avg_zsh}ms"

if [ $avg_zsh -lt 300 ]; then
    echo -e "${GREEN}✓ 优秀 (< 300ms)${NC}"
elif [ $avg_zsh -lt 500 ]; then
    echo -e "${YELLOW}⚠ 良好 (300-500ms)${NC}"
else
    echo -e "${RED}✗ 需要优化 (> 500ms)${NC}"
    echo "建议: 运行 'make clean_zinit_cache' 清理缓存"
fi

echo ""

# Vim 启动时间测试
echo "Vim 启动时间测试:"
echo "----------------------------------------"

vim_log="/tmp/vim_startup_$$.log"
vim --startuptime "$vim_log" -c quit 2>/dev/null

# 提取总启动时间
total_time=$(tail -1 "$vim_log" | awk '{print $1}')
echo "总启动时间: ${total_time}ms"

if (( $(echo "$total_time < 200" | bc -l) )); then
    echo -e "${GREEN}✓ 优秀 (< 200ms)${NC}"
elif (( $(echo "$total_time < 400" | bc -l) )); then
    echo -e "${YELLOW}⚠ 良好 (200-400ms)${NC}"
else
    echo -e "${RED}✗ 需要优化 (> 400ms)${NC}"
    echo "建议: 使用 'lvim' 或检查插件加载"
fi

# 显示最慢的 5 个插件
echo ""
echo "最慢的 5 个插件/配置:"
grep "sourcing" "$vim_log" | sort -k2 -n -r | head -5 | while read line; do
    time=$(echo "$line" | awk '{print $1}')
    file=$(echo "$line" | awk '{print $NF}')
    echo "  ${time}ms - $(basename $file)"
done

rm -f "$vim_log"

echo ""

# 磁盘使用情况
echo "配置文件磁盘使用:"
echo "----------------------------------------"

dotfiles_size=$(du -sh ~/dotfiles 2>/dev/null | awk '{print $1}')
vim_plugins_size=$(du -sh ~/.vim/plugged 2>/dev/null | awk '{print $1}' || echo "0B")
zinit_size=$(du -sh ~/.local/share/zinit 2>/dev/null | awk '{print $1}' || echo "0B")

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
