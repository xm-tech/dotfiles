#!/bin/bash
# 依赖检查脚本 - 检查 dotfiles 所需的可选依赖

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "========================================"
echo "  Dotfiles 依赖检查"
echo "========================================"
echo ""

# 核心依赖（必需）
CORE_DEPS=(
    "git:版本控制"
    "vim:编辑器"
    "zsh:Shell"
    "tmux:终端复用"
)

# 可选依赖（推荐）
OPTIONAL_DEPS=(
    "lua:z.lua 目录跳转"
    "fzf:模糊搜索"
    "starship:提示符美化"
    "icdiff:增强的 git diff"
    "tig:Git 浏览器"
    "bat:增强的 cat"
    "rg:快速搜索 (ripgrep)"
    "node:coc.nvim LSP"
)

check_command() {
    local cmd=$1
    local desc=$2
    
    if command -v "$cmd" &> /dev/null; then
        local version
        case "$cmd" in
            tmux) version=$(command tmux -V 2>&1 | head -1) ;;
            lua)  version=$(command lua -v 2>&1 | head -1 | cut -d' ' -f1-2) ;;
            vim)  version=$(command vim --version 2>&1 | sed -n '1s/.*IMproved \([0-9][0-9.]*\).*/vim \1/p') ;;
            *)    version=$(command "$cmd" --version 2>&1 | head -1 | cut -d' ' -f1-3) ;;
        esac
        echo -e "${GREEN}✓${NC} $cmd - $desc ${YELLOW}($version)${NC}"
        return 0
    else
        echo -e "${RED}✗${NC} $cmd - $desc ${RED}(未安装)${NC}"
        return 1
    fi
}

echo "核心依赖检查:"
echo "----------------------------------------"
missing_core=0
for dep in "${CORE_DEPS[@]}"; do
    IFS=':' read -r cmd desc <<< "$dep"
    if ! check_command "$cmd" "$desc"; then
        ((missing_core++))
    fi
done
echo ""

echo "可选依赖检查:"
echo "----------------------------------------"
missing_optional=0
for dep in "${OPTIONAL_DEPS[@]}"; do
    IFS=':' read -r cmd desc <<< "$dep"
    if ! check_command "$cmd" "$desc"; then
        ((missing_optional++))
    fi
done
echo ""

# 总结
echo "========================================"
if [ $missing_core -eq 0 ]; then
    echo -e "${GREEN}✓ 所有核心依赖已安装${NC}"
else
    echo -e "${RED}✗ 缺少 $missing_core 个核心依赖${NC}"
    echo -e "${YELLOW}请运行: brew install <缺少的包>${NC}"
fi

if [ $missing_optional -eq 0 ]; then
    echo -e "${GREEN}✓ 所有可选依赖已安装${NC}"
else
    echo -e "${YELLOW}⚠ 缺少 $missing_optional 个可选依赖（不影响基本使用）${NC}"
    echo -e "${YELLOW}推荐安装: brew install lua fzf starship icdiff tig bat ripgrep node${NC}"
fi
echo "========================================"

# 退出码
if [ $missing_core -gt 0 ]; then
    exit 1
fi
exit 0
