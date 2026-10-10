# Kiro CLI pre block. Keep at the top of this file.
[[ -f "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.pre.zsh" ]] && builtin source "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.pre.zsh"
# 设置 FUNCNEST 以避免嵌套函数调用过深的问题
FUNCNEST=500

# 启用 zprof 性能分析
# zmodload zsh/zprof
#

# 加载 zsh_private
[[ -f ~/.zsh_private ]] && source ~/.zsh_private

# 优化自动建议插件的性能
export ZSH_AUTOSUGGEST_MANUAL_REBIND=1  # 减少重新绑定的频率
export ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20  # 限制处理的缓冲区大小
export ZSH_AUTOSUGGEST_USE_ASYNC=1  # 确保使用异步模式

# Kiro CLI 预加载块（原 Amazon Q）
# 设置关键环境变量
export GO111MODULE=on
export GOPROXY=https://goproxy.cn,direct
# 公司内部 Go 私有仓库配置（GOPRIVATE/GOINSECURE/GONOSUMDB/GONOPROXY）
# 已移至 ~/.zsh_private，避免在公开仓库暴露内部域名


export GOPATH=$HOME/go
export PATH=$GOPATH/bin:$PATH

# 设置Java环境变量
export JAVA_HOME=/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home
export PATH=$JAVA_HOME/bin:$PATH
# CLASSPATH 需要包含 jar 文件，使用 glob 匹配
if [[ -d "$JAVA_HOME/lib" ]]; then
  export CLASSPATH=.:$JAVA_HOME/lib/*.jar
fi

# Android SDK (brew install --cask android-commandlinetools)
# ANDROID_HOME / PATH / sdk() 等函数都在 ~/.android.zsh，见 dotfiles/android.zsh
[[ -f ~/.android.zsh ]] && source ~/.android.zsh

# Draw Things CLI 模型目录（draw-things-cli 优先级：--models-dir > DRAWTHINGS_MODELS_DIR > 默认容器目录）
export DRAWTHINGS_MODELS_DIR="$HOME/dt-models"

# 设置 Qwen 环境变量
export OPENAI_BASE_URL="https://dashscope.aliyuncs.com/compatible-mode/v1"
export OPENAI_MODEL="qwen3-coder-plus"
export HOMEBREW_API_DOMAIN="https://mirrors.ustc.edu.cn/homebrew-bottles/api"
export HOMEBREW_BOTTLE_DOMAIN="https://mirrors.ustc.edu.cn/homebrew-bottles"
export HOMEBREW_BREW_GIT_REMOTE="https://mirrors.ustc.edu.cn/brew.git"
export HOMEBREW_CORE_GIT_REMOTE="https://mirrors.ustc.edu.cn/homebrew-core.git"
export HOMEBREW_PIP_INDEX_URL="https://pypi.mirrors.ustc.edu.cn/simple"
export HOMEBREW_INSTALL_FROM_API=1
export HOMEBREW_FORCE_BREWED_CURL=1
# 关掉 brew 命令前的自动更新 (install/outdated/upgrade/bundle/tap 不再先跑 brew update,
# 也不再刷新 API 元数据)。注意 brew 的 shell 层只判断"非空", 所以 =0/=false 照样跳过,
# 想临时放行必须 unset: `env -u HOMEBREW_NO_AUTO_UPDATE brew install ...`
# (Ruby 层把 0/false/no/off 当作关闭, 因此 =0 只会恢复 API 元数据刷新, 不会跑 brew update)
# 想保留自动更新只降频, 改用: export HOMEBREW_API_AUTO_UPDATE_SECS=86400
export HOMEBREW_NO_AUTO_UPDATE=1

# dotnet cnf, 临时的
export DOTNET_ROOT="/usr/local/share/dotnet"
export DOTNET_TOOLS="$HOME/.dotnet/tools"
export PATH=$PATH:$DOTNET_TOOLS

# API keys and sensitive configs are in ~/.zsh_private (see .zsh_private.example)
if [[ -f ~/.local/share/zinit/zinit.git/zinit.zsh ]]; then
  source ~/.local/share/zinit/zinit.git/zinit.zsh
#   
  # 加载 zinit 插件配置
  [[ -f ~/.zinit-load.zsh ]] && source ~/.zinit-load.zsh
fi

# z.lua 延迟加载（放在配置末尾，在 Starship 等加载完后）
# 使用 once 标志避免重复加载

# 优化 zsh 内置功能
# 注意：不能用 { ... } &! 后台执行——子 shell 中的设置不会影响当前 shell
# 减少历史记录的处理开销
HISTSIZE=5000
SAVEHIST=5000
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
setopt HIST_SAVE_NO_DUPS

# 减少目录堆栈的开销
DIRSTACKSIZE=5
setopt AUTO_PUSHD
setopt PUSHD_IGNORE_DUPS
setopt PUSHD_SILENT

# Kiro CLI 后加载块
# 保留 zprof 以便查看优化效果
# zprof

# yarn global bin 的实际路径（硬编码避免每次启动 fork yarn 进程，拖慢启动）
export PATH="/opt/homebrew/bin:$PATH"
export PUPPETEER_EXECUTABLE_PATH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

# z.lua 加载 - 放在末尾确保其他配置已加载
# 使用 'once' 标志避免重复加载
if [[ -f ~/.z.lua ]]; then
  eval "$(lua ~/.z.lua --init zsh once enhanced)"
fi

# Kiro CLI post block. Keep at the bottom of this file.
[[ -f "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.post.zsh" ]] && builtin source "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.post.zsh"

# kimi-code
export PATH="/Users/maxiongmiao/.kimi-code/bin:$PATH"
