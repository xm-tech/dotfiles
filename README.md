# My Personal Dotfiles

![overview](img/overview.png "overview")

高度优化的 macOS 开发环境配置，专注于性能和模块化设计。

## ✨ 特性

- 🚀 **高性能**: Vim 三级性能模式，Zsh 延迟加载，启动时间 <300ms
- 🧩 **模块化**: Vim 7 模块配置，Zsh 功能分离
- 🔧 **自动化**: Makefile 管理，一键安装/清理/备份
- 🎨 **开发友好**: 常用 Git 别名，K8s 函数，fzf/z.lua 集成

## 📦 核心工具

- **编辑器**: Vim + coc.nvim (LSP)
- **Shell**: Zsh + Zinit + Starship
- **终端**: Tmux + TPM
- **版本控制**: Git + icdiff + tig
- **搜索**: fzf + LeaderF + z.lua

## 🚀 快速开始

### 前提条件

macOS 系统（其他系统需手动安装依赖）

> Alacritty 的 cask 已被 Homebrew 禁用，需从
> [alacritty releases](https://github.com/alacritty/alacritty/releases) 手动安装 0.17+；
> `make install` 只负责把 `alacritty.toml` 链接到 `~/.config/alacritty/`。

### 新机器安装

```bash
# 1. 克隆仓库
git clone https://github.com/xm-tech/dotfiles.git ~/dotfiles
cd ~/dotfiles

# 2. 安装 Homebrew 依赖（make install 会自动执行，可先手动跑或跳过）
make bundle_all   # Brewfile（brew/cask/vscode）+ Brewfile.go（go 工具）

# 3. 部署配置文件（默认自动安装 Homebrew 依赖；SKIP_BREW=1 可跳过）
make install

# 4. 创建私有配置文件（不入库）
touch ~/.zsh_private && chmod 600 ~/.zsh_private
vim ~/.zsh_private  # 填入私有配置，例如：export XXX_API_KEY="..."

# 5. 重启终端或重新加载
source ~/.zshrc
```

### 旧机器迁移

```bash
# 导出当前 Homebrew 包列表（自动拆分 Brewfile / Brewfile.go）
make bundle_dump

# 提交并推送到远程仓库
git add Brewfile Brewfile.go
git commit -m "update: Brewfile"
git push
```

## 📖 使用指南

### Vim 性能模式

| 快捷键 | 功能 |
|--------|------|
| `<leader>tp` | 切换性能模式（Normal/Light/Heavy） |
| `<leader>em` | 紧急模式（严重卡顿时） |
| `:LightMode` | 启用轻量模式 |

> Leader 键为反斜杠 `\`，例如 `<leader>tp` 实际按 `\tp`。

### 特殊启动方式

```bash
lvim file.txt    # 轻量模式 Vim
pvim file.txt    # 无插件 Vim
```

### Git 常用别名

```bash
gs      # git status -sb
gl      # 美化的 git log
gd      # git diff (使用 icdiff)
gc      # git checkout
gcb     # git checkout -b
gp      # git push
gpl     # git pull
```

### Kubernetes 函数

```bash
kubeps [namespace]           # 查看 pods
kubelog <pod> <lines>        # 查看日志
kubelogin <namespace> <pod>  # 登录容器
```

## 🔧 Makefile 命令

```bash
make install              # 安装所有配置（自动安装 Homebrew 依赖）
make install SKIP_BREW=1  # 跳过 Homebrew 安装，只部署配置
make clean                # 清理符号链接、Zinit 缓存与 Vim 日志
make clean all            # 完全重装
make bundle               # 安装 Brewfile（brew/cask/vscode）
make bundle_go            # 安装 Brewfile.go 中的 go 工具
make bundle_all           # 两者都装
make bundle_check         # 离线对比 Brewfile 与实机，列出缺什么
make bundle_dump          # 导出 Homebrew 包列表（拆分到 Brewfile / Brewfile.go）
make brew-upgrade         # 升级 formula / cask / go 工具
make brew-cleanup         # 清理旧版本、缓存与不再依赖的包
make brew-status          # 查看过期包、Brewfile 差异、可清理空间
make clean_zinit_cache    # 清理 Zinit 缓存
make check_syntax         # 检查 shell/vim/tmux/JSON 配置语法
make benchmark            # 启动性能基准测试
make help                 # 查看所有命令
```

> `brew bundle check` 会把「已安装但版本旧」的包也算作不满足；本仓库的
> `make bundle_check` 只检查缺包。版本过旧请用 `make brew-status` 查看、
> `make brew-upgrade` 升级。

## 📁 项目结构

```
dotfiles/
├── vimrc                 # Vim 主配置
├── vim/config/           # Vim 模块化配置
│   ├── basic.vim         # 基础设置
│   ├── performance.vim   # 性能优化
│   ├── plugins.vim       # 插件配置
│   ├── mappings.vim      # 快捷键
│   ├── filetypes.vim     # 文件类型
│   ├── statusline.vim    # 状态栏
│   └── logging.vim       # 日志
├── plugin/init/          # Vim 启动时自动加载的插件脚本（rsync 到 ~/.vim/plugin）
├── zshrc                 # Zsh 主配置
├── zprofile              # 登录 shell（brew shellenv）
├── aliases.zsh           # 别名定义
├── funcs.zsh             # 函数定义（含 K8s 函数）
├── proxy.zsh             # 代理管理
├── android.zsh           # Android SDK 环境与工具函数
├── zinit-load.zsh        # Zinit 插件
├── gitconfig-xm-tech     # 链接为 ~/.gitconfig（私有 URL 放 ~/.gitconfig_private）
├── git.commit.template   # Git 提交信息模板
├── tmux.conf             # Tmux 配置
├── alacritty.toml        # Alacritty 配置（CMD 键位映射到 tmux 前缀）
├── tigrc                 # tig 配置
├── coc-settings.json     # coc.nvim 配置
├── starship.toml         # 提示符配置
├── fzf-git.sh/           # submodule：fzf-git
├── z.lua/                # submodule：z.lua
├── tmux/plugins/tpm/     # submodule：Tmux Plugin Manager
├── scripts/              # 依赖检查 / 语法检查 / 性能基准 / Brewfile 对比
├── docs/                 # 详细文档（故障排查指南）
├── notes/                # 个人笔记与 demo（非配置类内容）
├── Makefile              # 自动化脚本
├── install.sh            # 一键安装（make clean && make）
├── Brewfile              # Homebrew 包清单（brew/cask/tap/vscode）
├── Brewfile.go           # go 工具清单（go install，单独安装）
├── LICENSE               # MIT
└── AUTHORS               # 作者
```

## 🐛 故障排查

### Vim 卡顿

1. 按 `<leader>tp` 循环切换性能模式（Normal → Light → Heavy）
2. 使用 `lvim` 或 `pvim` 启动
3. 查看 [故障排查指南](docs/troubleshooting.md#vim-相关问题) 的 Vim 章节

### Vim 日志

`~/.vim/logs` 默认只记录错误；每次启动会自动清理 7 天前或超出最近 100 个的旧日志。
排查问题时用 `:SetLogLevel 4` 临时打开调试日志，`:CleanupOldLogs` 可手动清理。

### Zsh 启动慢

```bash
# 清理 Zinit 缓存
make clean_zinit_cache
source ~/.zshrc
```

### Git 别名不生效

```bash
# 清理缓存并重装
make clean all
```

## 📝 自定义配置

### 添加私有配置

编辑 `~/.zsh_private`（不会被 git 追踪）：

```bash
# 私有 API keys
export MY_API_KEY="xxx"

# 私有别名
alias myserver="ssh user@server"

# Qwen 兼容端点（不要全局改 OPENAI_*，会覆盖官方 key 的默认端点）
export OPENAI_BASE_URL="https://dashscope.aliyuncs.com/compatible-mode/v1"
export OPENAI_MODEL="qwen3-coder-plus"
```

### 私有 Git 配置

公司内部仓库地址等机器相关配置写 `~/.gitconfig_private`（不会被 git 追踪），
`gitconfig-xm-tech` 已通过 `[include]` 引入：

```ini
[url "http://git.internal.example.com:10888/"]
    insteadOf = http://git.internal.example.com/
```

### 修改 Vim 配置

编辑对应的模块文件：
- 快捷键 → `vim/config/mappings.vim`
- 插件 → `vim/config/plugins.vim`
- 性能 → `vim/config/performance.vim`

## 📚 相关文档

- [故障排查指南](docs/troubleshooting.md) - 常见问题解决方案
- [Vim 配置与快捷键](vimrc) - 入口配置与模块说明
- [依赖检查](scripts/check_deps.sh) - 运行 `./scripts/check_deps.sh` 检查依赖
- [Makefile 命令详解](Makefile) - 运行 `make help` 查看所有命令

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

MIT License - 详见 [LICENSE](LICENSE)
