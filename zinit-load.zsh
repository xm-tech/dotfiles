# zinit 插件管理器配置文件

# 设置 FUNCNEST 以避免嵌套函数调用过深的问题
FUNCNEST=500

# 使用 Starship 提示工具（本地安装方式，避免网络请求）
# 检查 starship 是否已安装
if (( $+commands[starship] )); then
  # 创建本地缓存文件
  if [[ ! -f ${ZINIT[SNIPPETS_DIR]}/starship/init.zsh ]] || [[ $(date +%s) -gt $(( $(stat -f %m ${ZINIT[SNIPPETS_DIR]}/starship/init.zsh 2>/dev/null || echo 0) + 604800 )) ]]; then
    # 创建目录（如果不存在）
    mkdir -p ${ZINIT[SNIPPETS_DIR]}/starship
    # 生成初始化脚本和补全
    starship init zsh > ${ZINIT[SNIPPETS_DIR]}/starship/init.zsh
    starship completions zsh > ${ZINIT[SNIPPETS_DIR]}/starship/_starship
    echo "# 生成于 $(date)" >> ${ZINIT[SNIPPETS_DIR]}/starship/init.zsh
  fi
  
  # 加载本地缓存的初始化脚本
  zinit ice as"command" src"init.zsh"
  zinit snippet ${ZINIT[SNIPPETS_DIR]}/starship/init.zsh
else
  echo "警告: starship 未安装，请使用 'brew install starship' 安装"
fi

# 延迟加载语法高亮（wait 4 秒，避免拖慢首屏）
zinit ice wait'4' lucid
zinit light zsh-users/zsh-syntax-highlighting

# 延迟加载 fzf-git
[[ -f ~/.fzf-git.sh ]] && {
  zinit ice wait'3' lucid
  zinit snippet ~/.fzf-git.sh
}

# 延迟加载自动补全，并优化补全系统
zinit ice wait'3' lucid atinit'
  zstyle ":completion:*:commands" rehash 1
  zstyle ":completion:*" accept-exact "*(N)"
  zstyle ":completion:*" use-cache on
  zstyle ":completion:*" cache-path "$HOME/.zcompcache"
  zicompinit
  zicdreplay
'
# 延迟加载常用别名和函数
[[ -f ~/.aliases.zsh ]] && {
  zinit ice wait'2' lucid
  zinit snippet ~/.aliases.zsh
}

[[ -f ~/.funcs.zsh ]] && {
  zinit ice wait'2' lucid
  zinit snippet ~/.funcs.zsh
}

[[ -f ~/.git.zsh ]] && {
  zinit ice wait'2' lucid
  zinit snippet ~/.git.zsh
}


# 加载代理 funcs 配置
[[ -f ~/.proxy.zsh ]] && {
  zinit ice wait'2' lucid
  zinit snippet ~/.proxy.zsh
}

# 使用本地缓存的 fzf 补全和键绑定
if (( $+commands[fzf] )); then
  # 创建本地缓存文件
  if [[ ! -f ${ZINIT[SNIPPETS_DIR]}/fzf/fzf.zsh ]] || [[ $(date +%s) -gt $(( $(stat -f %m ${ZINIT[SNIPPETS_DIR]}/fzf/fzf.zsh 2>/dev/null || echo 0) + 604800 )) ]]; then
    # 创建目录（如果不存在）
    mkdir -p ${ZINIT[SNIPPETS_DIR]}/fzf
    # 生成 fzf 脚本
    fzf --zsh > ${ZINIT[SNIPPETS_DIR]}/fzf/fzf.zsh
    echo "# 生成于 $(date)" >> ${ZINIT[SNIPPETS_DIR]}/fzf/fzf.zsh
  fi

  # 加载本地缓存的 fzf 脚本
  zinit ice wait'2' lucid
  zinit snippet ${ZINIT[SNIPPETS_DIR]}/fzf/fzf.zsh
else
  echo "警告: fzf 未安装，请使用 'brew install fzf' 安装"
fi

# z.lua 通过 zshrc 后台异步加载（已移除 zinit 管理）
