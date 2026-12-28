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
    "zprofile"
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

# 检查 Bash 脚本语法
echo "检查 Bash 脚本语法..."
echo "----------------------------------------"

bash_files=(
    "install.sh"
    "scripts/benchmark.sh"
    "scripts/brew_check.sh"
    "scripts/brew_dump.sh"
    "scripts/check_deps.sh"
    "scripts/check_syntax.sh"
)

for file in "${bash_files[@]}"; do
    if [ -f "$file" ]; then
        if bash -n "$file" 2>/dev/null; then
            echo -e "${GREEN}✓${NC} $file"
        else
            echo -e "${RED}✗${NC} $file - 语法错误"
            bash -n "$file" 2>&1 | head -3
            errors=$((errors + 1))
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
# 使用临时 HOME 搭建仓库内配置的最小目录，避免依赖 ~/.vim 是否已安装
if [ -f "vimrc" ]; then
    vim_tmp_home=$(mktemp -d)
    mkdir -p "$vim_tmp_home/.vim/autoload" "$vim_tmp_home/.vim/config" "$vim_tmp_home/.vim/colors"
    if [ -f "plug.vim" ]; then
        cp plug.vim "$vim_tmp_home/.vim/autoload/plug.vim"
    fi
    ln -s "$PWD/vim/config/"*.vim "$vim_tmp_home/.vim/config/"
    printf '" stub for syntax check\n' > "$vim_tmp_home/.vim/colors/molokai.vim"
    vim_err=$(mktemp)
    if HOME="$vim_tmp_home" vim -u NONE -i NONE -es -c "source vimrc" -c "quit" 2>"$vim_err"; then
        echo -e "${GREEN}✓${NC} vimrc (包含所有模块)"
    else
        echo -e "${RED}✗${NC} vimrc - 语法错误"
        head -5 "$vim_err"
        errors=$((errors + 1))
    fi
    rm -f "$vim_err"
    rm -rf "$vim_tmp_home"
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

# 校验 JSONC（允许 //、/* */ 注释与尾随逗号）
validate_jsonc() {
    python3 - "$1" <<'PY'
import json
import re
import sys

path = sys.argv[1]
with open(path, encoding='utf-8') as f:
    src = f.read()

out = []
i, n = 0, len(src)
in_str = False
escape = False
while i < n:
    c = src[i]
    if in_str:
        out.append(c)
        if escape:
            escape = False
        elif c == '\\':
            escape = True
        elif c == '"':
            in_str = False
        i += 1
    elif c == '"':
        in_str = True
        out.append(c)
        i += 1
    elif c == '/' and i + 1 < n and src[i + 1] == '/':
        i += 2
        while i < n and src[i] != '\n':
            i += 1
    elif c == '/' and i + 1 < n and src[i + 1] == '*':
        i += 2
        while i + 1 < n and not (src[i] == '*' and src[i + 1] == '/'):
            i += 1
        i += 2
    else:
        out.append(c)
        i += 1

clean = re.sub(r',(\s*[}\]])', r'\1', ''.join(out))
try:
    json.loads(clean)
except json.JSONDecodeError as exc:
    print(exc)
    sys.exit(1)
PY
}

for file in "${json_files[@]}"; do
    if [ -f "$file" ]; then
        if ! command -v python3 >/dev/null 2>&1; then
            echo -e "${YELLOW}⚠${NC} $file - 未安装 python3，跳过 JSONC 校验"
        elif json_err=$(validate_jsonc "$file" 2>&1); then
            if [[ "$file" == "coc-settings.json" ]]; then
                echo -e "${GREEN}✓${NC} $file (JSONC 格式，支持注释)"
            else
                echo -e "${GREEN}✓${NC} $file"
            fi
        else
            echo -e "${RED}✗${NC} $file - JSON 格式错误"
            printf '%s\n' "$json_err" | head -3
            errors=$((errors + 1))
        fi
    else
        echo -e "${YELLOW}⚠${NC} $file - 文件不存在"
    fi
done

echo ""

# 检查 TOML 配置语法
echo "检查 TOML 配置语法..."
echo "----------------------------------------"

if [ -f "starship.toml" ]; then
    if command -v starship >/dev/null 2>&1; then
        if STARSHIP_CONFIG="$PWD/starship.toml" starship print-config >/dev/null 2>&1; then
            echo -e "${GREEN}✓${NC} starship.toml"
        else
            echo -e "${RED}✗${NC} starship.toml - 语法错误"
            STARSHIP_CONFIG="$PWD/starship.toml" starship print-config 2>&1 >/dev/null | head -3
            errors=$((errors + 1))
        fi
    else
        echo -e "${YELLOW}⚠${NC} starship 未安装，跳过 starship.toml 校验"
    fi
else
    echo -e "${YELLOW}⚠${NC} starship.toml - 文件不存在"
fi

if [ -f "alacritty.toml" ]; then
    alacritty_bin=$(command -v alacritty || true)
    if [ -z "$alacritty_bin" ] && [ -x "/Applications/Alacritty.app/Contents/MacOS/alacritty" ]; then
        alacritty_bin="/Applications/Alacritty.app/Contents/MacOS/alacritty"
    fi
    if [ -n "$alacritty_bin" ]; then
        if "$alacritty_bin" migrate --dry-run --config-file "$PWD/alacritty.toml" >/dev/null 2>&1; then
            echo -e "${GREEN}✓${NC} alacritty.toml"
        else
            echo -e "${RED}✗${NC} alacritty.toml - 语法错误"
            "$alacritty_bin" migrate --dry-run --config-file "$PWD/alacritty.toml" 2>&1 >/dev/null | head -3
            errors=$((errors + 1))
        fi
    else
        echo -e "${YELLOW}⚠${NC} alacritty 未安装，跳过 alacritty.toml 校验"
    fi
else
    echo -e "${YELLOW}⚠${NC} alacritty.toml - 文件不存在"
fi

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
