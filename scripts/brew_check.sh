#!/bin/bash
# 离线检查 Brewfile / Brewfile.go 与实机的差集（不联网、不校验版本）
# 用法：make bundle_check
#
# 注意：
# - formula 可能带 tap 前缀（如 drawthingsai/draw-things/draw-things-cli），也按短名兜底匹配
# - 部分包被 Homebrew 改名/设为别名（如 sdl2-compat 的 keg 仍叫 sdl2），用 brew info 的 installed 字段判定
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

fail=0

echo "Checking Brewfile / Brewfile.go against installed packages..."
echo "----------------------------------------"

missing_formula=""
while IFS= read -r name; do
  [ -z "$name" ] && continue
  if brew list --formula "$name" >/dev/null 2>&1 \
     || brew list --formula "${name##*/}" >/dev/null 2>&1; then
    continue
  fi
  # 别名/改名场景：brew info 会报告已安装的 keg
  if brew info --json=v2 "$name" 2>/dev/null | grep -q '"installed": *\[{'; then
    continue
  fi
  missing_formula+="$name"$'\n'
done < <(sed -n 's/^brew "\([^"]*\)".*/\1/p' Brewfile | sort -u)

missing_cask=""
while IFS= read -r name; do
  [ -z "$name" ] && continue
  brew list --cask "$name" >/dev/null 2>&1 || missing_cask+="$name"$'\n'
done < <(sed -n 's/^cask "\([^"]*\)".*/\1/p' Brewfile | sort -u)

missing_tap=$(comm -23 \
  <(sed -n 's/^tap "\([^"]*\)".*/\1/p' Brewfile | sort -u) \
  <(brew tap 2>/dev/null | sort -u))

print_missing() {
  local kind=$1 list=$2
  [ -z "$list" ] && return 0
  echo "缺少 $kind:"
  printf '%s\n' "$list" | sed '/^$/d; s/^/  - /'
  fail=1
}

print_missing "tap"     "$missing_tap"
print_missing "formula" "$missing_formula"
print_missing "cask"    "$missing_cask"

# vscode 扩展
missing_vscode=""
if command -v code >/dev/null 2>&1; then
  installed_ext=$(code --list-extensions 2>/dev/null | tr '[:upper:]' '[:lower:]' | sort -u)
  declared_ext=$(sed -n 's/^vscode "\([^"]*\)".*/\1/p' Brewfile | tr '[:upper:]' '[:lower:]' | sort -u)
  missing_vscode=$(comm -23 <(echo "$declared_ext") <(echo "$installed_ext"))
fi
print_missing "vscode 扩展" "$missing_vscode"

# Brewfile.go 里的 go 工具：命令名 = 路径最后一段
missing_go=""
while IFS= read -r pkg; do
  bin=${pkg##*/}
  command -v "$bin" >/dev/null 2>&1 || missing_go+="$bin "
done < <(sed -n 's/^go "\([^"]*\)".*/\1/p' Brewfile.go)
if [ -n "$missing_go" ]; then
  echo "缺少 go 工具:"
  for bin in $missing_go; do echo "  - $bin"; done
  fail=1
fi

echo "----------------------------------------"
if [ $fail -eq 0 ]; then
  echo "✓ Brewfile / Brewfile.go 与实机一致"
  exit 0
else
  echo "✗ 存在未安装的包，运行 make bundle_all 安装"
  exit 1
fi
