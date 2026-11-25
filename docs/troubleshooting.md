# 故障排查指南

本文档收集了使用 dotfiles 时可能遇到的常见问题及解决方案。

## 目录

- [Vim 相关问题](#vim-相关问题)
- [Zsh 相关问题](#zsh-相关问题)
- [Git 相关问题](#git-相关问题)
- [Tmux 相关问题](#tmux-相关问题)
- [coc.nvim 相关问题](#cocnvim-相关问题)

---

## Vim 相关问题

### 问题：Vim 严重卡顿，无法编辑

**症状**：打开文件后 Vim 响应缓慢，输入延迟明显

**解决方案**：

1. **立即缓解** - 按 `<leader>em` 启用紧急模式
   ```vim
   " 或在命令模式输入
   :LightMode
   ```

2. **切换性能模式** - 按 `<leader>tp` 循环切换三种模式：
   - Normal：完整功能
   - Light：禁用部分视觉效果
   - Heavy：禁用语法高亮和 coc

3. **使用轻量启动**：
   ```bash
   lvim file.txt    # 轻量模式
   pvim file.txt    # 无插件模式
   ```

4. **检查文件大小**：
   ```bash
   ls -lh file.txt
   # 如果 >500KB，会自动禁用部分功能
   ```

5. **检查 tmux 环境**：
   ```bash
   echo $TMUX
   # 如果在 tmux 中，性能优化会自动启用
   ```

**预防措施**：
- 大文件编辑优先使用 `lvim`
- 在 tmux 中编辑时注意性能模式
- 定期清理 vim 缓存：`rm -rf ~/.vim/plugged/*/doc/tags`

---

### 问题：coc.nvim 补全不工作

**症状**：输入代码时没有自动补全提示

**解决方案**：

1. **检查 coc 状态**：
   ```vim
   :CocInfo
   ```

2. **检查 Node.js**：
   ```bash
   node --version  # 需要 >= 14.14
   ```

3. **重启 coc**：
   ```vim
   :CocRestart
   ```

4. **检查扩展**：
   ```vim
   :CocList extensions
   ```

5. **手动安装扩展**：
   ```vim
   :CocInstall coc-json coc-pyright coc-go
   ```

6. **查看日志**：
   ```vim
   :CocOpenLog
   ```

**常见原因**：
- Node.js 版本过低
- coc 扩展未安装
- 语言服务器未启动（如 gopls、pyright）

---

### 问题：插件无法安装

**症状**：运行 `:PlugInstall` 后插件安装失败

**解决方案**：

1. **检查网络**：
   ```bash
   curl -I https://github.com
   ```

2. **使用代理**（如果需要）：
   ```bash
   # 在 ~/.zsh_private 中设置
   export HTTP_PROXY="http://proxy:port"
   export HTTPS_PROXY="http://proxy:port"
   ```

3. **手动克隆插件**：
   ```bash
   cd ~/.vim/plugged
   git clone https://github.com/author/plugin.git
   ```

4. **检查 vim-plug**：
   ```bash
   ls -la ~/.vim/autoload/plug.vim
   ```

5. **重新安装 vim-plug**：
   ```bash
   cd ~/dotfiles
   make update_vim_plug
   ```

---

## Zsh 相关问题

### 问题：Zsh 启动非常慢（>1秒）

**症状**：打开新终端窗口需要等待较长时间

**解决方案**：

1. **清理 zinit 缓存**：
   ```bash
   make clean_zinit_cache
   source ~/.zshrc
   ```

2. **性能分析**：
   ```bash
   # 在 zshrc 开头添加
   zmodload zsh/zprof
   
   # 在 zshrc 结尾添加
   zprof
   ```

3. **禁用慢速插件**：
   编辑 `~/.zinit-load.zsh`，注释掉可疑插件

4. **检查 .zsh_private**：
   ```bash
   cat ~/.zsh_private
   # 确保没有耗时的命令（如 conda init）
   ```

5. **重新编译 zsh 函数**：
   ```bash
   rm -f ~/.zcompdump*
   exec zsh
   ```

**性能目标**：
- 正常启动时间：< 300ms
- 如果 > 500ms，需要排查

---

### 问题：Git 别名不生效

**症状**：输入 `gs` 等别名提示 `command not found`

**解决方案**：

1. **检查别名是否加载**：
   ```bash
   alias gs
   # 应该显示：gs='command git status -sb'
   ```

2. **清理缓存并重装**：
   ```bash
   make clean_zinit_cache
   source ~/.zshrc
   ```

3. **检查符号链接**：
   ```bash
   ls -la ~/.aliases.zsh
   # 应该指向 ~/dotfiles/aliases.zsh
   ```

4. **手动加载**：
   ```bash
   source ~/.aliases.zsh
   ```

5. **检查冲突**：
   ```bash
   which gs
   # 如果指向其他命令（如 ghostscript），需要使用 command
   ```

**常见原因**：
- zinit 缓存了旧版本
- 符号链接断开
- 系统命令冲突（如 gs → ghostscript）

---

### 问题：`command not found: hub`

**症状**：运行 git 命令时提示找不到 hub

**解决方案**：

1. **取消 git 别名**：
   ```bash
   unalias git
   ```

2. **清理 zinit 缓存**：
   ```bash
   make clean_zinit_cache
   ```

3. **重新加载配置**：
   ```bash
   source ~/.zshrc
   ```

4. **检查是否还有 hub 引用**：
   ```bash
   grep -r "hub" ~/dotfiles/*.zsh
   ```

**原因**：
- 旧版本配置中 `git` 被别名为 `hub`
- zinit 缓存了旧的 aliases.zsh

---

## Git 相关问题

### 问题：git diff 显示异常

**症状**：`gd` 命令输出格式不正确或报错

**解决方案**：

1. **检查 icdiff 是否安装**：
   ```bash
   which icdiff
   ```

2. **安装 icdiff**：
   ```bash
   brew install icdiff
   ```

3. **临时使用原生 diff**：
   ```bash
   git diff  # 不使用别名
   ```

4. **检查 git 配置**：
   ```bash
   git config --global alias.di
   # 应该显示：icdiff
   ```

---

### 问题：git commit 模板不生效

**症状**：提交时没有显示自定义模板

**解决方案**：

1. **检查配置**：
   ```bash
   git config --global commit.template
   # 应该指向 ~/dotfiles/git.commit.template
   ```

2. **重新设置**：
   ```bash
   cd ~/dotfiles
   make git_setup
   ```

3. **手动设置**：
   ```bash
   git config --global commit.template ~/dotfiles/git.commit.template
   ```

---

## Tmux 相关问题

### 问题：Tmux 插件未安装

**症状**：tmux 状态栏显示异常，插件功能不可用

**解决方案**：

1. **安装 TPM**：
   ```bash
   make install_tmux_plugin_manager
   ```

2. **在 tmux 中安装插件**：
   - 启动 tmux：`tmux`
   - 按 `Ctrl-q` + `I`（大写 I）

3. **检查 TPM 路径**：
   ```bash
   ls -la ~/.tmux/plugins/tpm
   ```

4. **手动安装插件**：
   ```bash
   ~/.tmux/plugins/tpm/bin/install_plugins
   ```

---

### 问题：Tmux 快捷键不工作

**症状**：按 `Ctrl-q` 无响应

**解决方案**：

1. **检查前缀键**：
   ```bash
   tmux show-options -g prefix
   # 应该显示：C-q
   ```

2. **重新加载配置**：
   - 在 tmux 中按 `Ctrl-q` + `r`

3. **检查配置文件**：
   ```bash
   ls -la ~/.tmux.conf
   # 应该指向 ~/dotfiles/tmux.conf
   ```

4. **测试基本功能**：
   - `Ctrl-q` + `c`：新建窗口
   - `Ctrl-q` + `d`：分离会话

---

### 问题：升级 tmux 后 `tmux a` 报 `open terminal failed: not a terminal`

**症状**：`tmux ls` 能正常列出会话，但 `tmux a` 报错：

```text
open terminal failed: not a terminal
```

常见于用 Homebrew 升级 tmux 之后，旧 server 仍在运行。

**原因**：client 与 server 版本不一致。升级后的新 client 连接旧 server 时协议不匹配；`tmux ls` 不初始化终端，所以看起来正常。

**排查**：

```bash
tmux -V                       # 新 client 版本
tmux display -p '#{version}'  # 正在运行的 server 版本
```

**解决**：

1. 先保存工作（如 `Ctrl-q` + `Ctrl-s` 触发 tmux-resurrect 保存）。
2. 退出所有客户端，重启 server：
   ```bash
   tmux kill-server
   tmux new -s ludo
   ```
   注意：这会杀掉 server 里正在运行的程序；resurrect 恢复的是布局和启动命令，进程状态不会恢复。
3. 若必须保留旧会话，可临时安装与 server 相同版本的 tmux client 来 attach。

---

### 问题：Claude Code / pi 提示 extended-keys 或 extended-keys-format

**症状**：Claude Code 提示 `tmux extended-keys is off`；或 pi 提示 `extended-keys-format is xterm. Pi works best with csi-u`。

**解决**：确认 `~/.tmux.conf`（本仓库 `tmux.conf`）包含：

```tmux
set -s extended-keys on
set -s extended-keys-format csi-u
set -as terminal-features 'alacritty:extkeys'
```

然后：

1. 执行 `tmux source-file ~/.tmux.conf`
2. detach / attach 一次（terminal features 在 attach 时应用）
3. 重启 Claude Code / pi

---

## coc.nvim 相关问题

### 问题：Python 补全不工作

**症状**：编辑 Python 文件时没有补全

**解决方案**：

1. **安装 pyright**：
   ```vim
   :CocInstall coc-pyright
   ```

2. **检查 Python 路径**：
   ```vim
   :CocCommand python.setInterpreter
   ```

3. **检查 pyright 状态**：
   ```vim
   :CocCommand workspace.showOutput pyright
   ```

---

### 问题：Go 补全不工作

**症状**：编辑 Go 文件时没有补全

**解决方案**：

1. **安装 gopls**：
   ```bash
   go install golang.org/x/tools/gopls@latest
   ```

2. **安装 coc-go**：
   ```vim
   :CocInstall coc-go
   ```

3. **检查 GOPATH**：
   ```bash
   echo $GOPATH
   go env GOPATH
   ```

---

## 通用排查步骤

### 完全重装

如果问题无法解决，尝试完全重装：

```bash
cd ~/dotfiles

# 1. 备份私有配置
cp ~/.zsh_private ~/zsh_private.backup

# 2. 完全清理
make clean

# 3. 重新安装
make install

# 4. 恢复私有配置
cp ~/zsh_private.backup ~/.zsh_private

# 5. 重启终端
exec zsh
```

### 检查依赖

```bash
cd ~/dotfiles
./scripts/check_deps.sh
```

### 查看日志

```bash
# Vim 启动日志
vim --startuptime /tmp/vim.log -c quit
cat /tmp/vim.log

# Zsh 性能分析
# 在 ~/.zshrc 开头添加：zmodload zsh/zprof
# 在 ~/.zshrc 结尾添加：zprof
```

---

## 获取帮助

如果以上方法都无法解决问题：

1. 查看 [README.md](../README.md) 了解基本用法
2. 查看 [Vim 配置与快捷键](../vimrc) 了解配置结构
3. 提交 Issue 到 GitHub 仓库
4. 检查相关工具的官方文档

---

## 常用命令速查

```bash
# Makefile 命令
make help                 # 查看所有命令
make install              # 安装配置
make clean                # 清理配置
make clean_zinit_cache    # 清理 zinit 缓存
make bundle               # 安装 Homebrew 包

# Vim 命令
:PlugInstall              # 安装插件
:PlugUpdate               # 更新插件
:CocInfo                  # coc 信息
:CocRestart               # 重启 coc

# Zsh 命令
source ~/.zshrc           # 重新加载配置
exec zsh                  # 重启 zsh
alias                     # 查看所有别名
```
