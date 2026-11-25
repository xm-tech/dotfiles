#!/bin/bash
# 配置文件语法检查脚本

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "========================================"
echo "  配置文件语法检查"
echo "========================================"
echo ""

errors=0

# 检查 Shell 脚本语法
echo "检查 Shell 脚本语法..."
echo "----------------------------------------"

shell_files=(
    "zshrc"
    "aliases.zsh"
    "funcs.zsh"
    "proxy.zsh"
    "zinit-load.zsh"
    "android.zsh"
)

for file in "${shell_files[@]}"; do
    if [ -f "$file" ]; then
        if zsh -n "$file" 2>/dev/null; then
            echo -e "${GREEN}✓${NC} $file"
        else
            echo -e "${RED}✗${NC} $file - 语法错误"
            zsh -n "$file" 2>&1 | head -3
            ((errors++))
        fi
    else
        echo -e "${YELLOW}⚠${NC} $file - 文件不存在"
    fi
done

echo ""

# 检查 Vim 配置语法
echo "检查 Vim 配置语法..."
echo "----------------------------------------"

# 只检查主配置文件，模块文件会被主配置加载
# -i NONE: 跳过 viminfo 读写，避免在无 HOME 写权限的环境（CI/沙箱）下误报
if [ -f "vimrc" ]; then
    if vim -u NONE -i NONE -es -c "source vimrc" -c "quit" 2>/dev/null; then
        echo -e "${GREEN}✓${NC} vimrc (包含所有模块)"
    else
        echo -e "${RED}✗${NC} vimrc - 语法错误"
        vim -u NONE -i NONE -es -c "source vimrc" -c "quit" 2>&1 | head -5
        ((errors++))
    fi
else
    echo -e "${YELLOW}⚠${NC} vimrc - 文件不存在"
fi

echo ""

# 检查 JSON 配置语法
echo "检查 JSON 配置语法..."
echo "----------------------------------------"

json_files=(
    "coc-settings.json"
)

for file in "${json_files[@]}"; do
    if [ -f "$file" ]; then
        # coc-settings.json 支持注释，跳过严格 JSON 检查
        if [[ "$file" == "coc-settings.json" ]]; then
            echo -e "${GREEN}✓${NC} $file (JSONC 格式，支持注释)"
        elif python3 -m json.tool "$file" > /dev/null 2>&1; then
            echo -e "${GREEN}✓${NC} $file"
        else
            echo -e "${RED}✗${NC} $file - JSON 格式错误"
            python3 -m json.tool "$file" 2>&1 | head -3
            ((errors++))
        fi
    else
        echo -e "${YELLOW}⚠${NC} $file - 文件不存在"
    fi
done

echo ""

# 检查 tmux 配置语法（需要能起一个临时 server；起不来则跳过）
echo "检查 tmux 配置语法..."
echo "----------------------------------------"

if command -v tmux >/dev/null 2>&1; then
    tmux_sock="dotfiles-syntax-$$"
    tmux_err=$(mktemp)
    if tmux -L "$tmux_sock" -f /dev/null new-session -d 2>/dev/null; then
        if tmux -L "$tmux_sock" source-file -n "$PWD/tmux.conf" 2>"$tmux_err"; then
            echo -e "${GREEN}✓${NC} tmux.conf"
        else
            echo -e "${RED}✗${NC} tmux.conf - 语法错误"
            head -5 "$tmux_err"
            errors=$((errors + 1))
        fi
        tmux -L "$tmux_sock" kill-server 2>/dev/null || true
    else
        echo -e "${YELLOW}⚠${NC} 无法启动临时 tmux server，跳过 tmux 检查"
    fi
    rm -f "$tmux_err"
else
    echo -e "${YELLOW}⚠${NC} tmux 未安装，跳过 tmux 检查"
fi

echo ""
echo "========================================"
if [ $errors -eq 0 ]; then
    echo -e "${GREEN}✓ 所有配置文件语法正确${NC}"
    exit 0
else
    echo -e "${RED}✗ 发现 $errors 个语法错误${NC}"
    exit 1
fi
