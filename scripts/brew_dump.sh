#!/bin/bash
# 重新生成 Brewfile（tap/brew/cask/vscode）与 Brewfile.go（go 工具）
# 用法：make bundle_dump 或 scripts/brew_dump.sh
#
# 说明：
# - formula 使用 `brew leaves` 口径（只列顶层包），依赖包由 brew 自动安装，避免把依赖写进清单
# - go 工具沿用现有 Brewfile.go（brew 无法自动发现 go install 装的工具）
set -uo pipefail

cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Dumping Homebrew packages..."

{
  brew tap | sort | sed 's/^/tap "/; s/$/"/'
  brew leaves | sort | sed 's/^/brew "/; s/$/"/'
  brew list --cask 2>/dev/null | sort | sed 's/^/cask "/; s/$/"/'
  if command -v code >/dev/null 2>&1; then
    code --list-extensions 2>/dev/null | sort | sed 's/^/vscode "/; s/$/"/'
  fi
} > "$tmp/main"

grep -E '^go ' Brewfile.go | sort -u > "$tmp/go" || true

{
  echo "# Homebrew 包清单：tap / brew / cask / vscode（formula 为 brew leaves 口径）"
  echo "# go 工具见 Brewfile.go（单独安装：make bundle_go）"
  echo "# 由 make bundle_dump 生成"
  echo
  cat "$tmp/main"
} > Brewfile

{
  echo "# go install 工具（由 brew bundle 调用 go install 安装）"
  echo "# 单独安装：make bundle_go；全部安装：make bundle_all"
  echo
  cat "$tmp/go"
} > Brewfile.go

echo "Brewfile: $(grep -cE '^(brew|cask|tap|vscode) ' Brewfile) 项，Brewfile.go: $(grep -c '^go ' Brewfile.go) 项"
