# 登录 shell 启动时加载（macOS Terminal / iTerm2 默认登录 shell）
# 只放 brew 环境初始化；zshrc 中会 source 私有配置与插件

if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi
