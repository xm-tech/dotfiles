# =====================================================================
# Android SDK 环境 (Homebrew cask: android-commandlinetools)
# ---------------------------------------------------------------------
# 安装:
#   brew install --cask android-commandlinetools   # sdkmanager / avdmanager / apkanalyzer ...
#   brew install --cask android-platform-tools     # 可选: 独立于 SDK 的全局 adb/fastboot
#
# Homebrew 的 caveats 已经说明默认 SDK root 就是下面这个目录:
#   /opt/homebrew/share/android-commandlinetools
# cmdline-tools 位于 <root>/cmdline-tools/latest, sdkmanager 也能自己推断出该 root
# (所以 --sdk_root 只是显式声明)。这里导出 ANDROID_HOME 的真正目的,
# 是让 Gradle / AGP / IDE / 各种构建脚本也能定位到 SDK。
#
# 想换成自管目录 (例如 ~/Library/Android/sdk) 时, 在 ~/.zsh_private 里加一行:
#   export ANDROID_SDK_ROOT="$HOME/Library/Android/sdk"
# 本文件会优先采用它 (见下面第 1 节)。
#
# ⚠️ 不要往这个 root 里执行 `sdkmanager "cmdline-tools;latest"` ——
#    那正是 Homebrew 托管的 cmdline-tools/latest, 覆盖后 brew 升级会冲突。
#
# 本文件同时兼容 zsh 与 bash, 构建脚本里可以直接 source:
#   . "$HOME/.android.zsh"
#
# 备注: 这版 cmdline-tools 已把 sdkmanager 标记为 deprecated, 推荐改用新的
#      `android sdk`。但当前 cask 装出来的 bin/android 带着 com.apple.quarantine
#      属性, 在 macOS 上会被 Gatekeeper 直接 Killed: 9。想用新命令的话执行:
#        sudo xattr -dr com.apple.quarantine /opt/homebrew/share/android-commandlinetools
#      在此之前, sdkmanager 仍然是可用的选择 (本文件用的就是它)。
# =====================================================================


# ---------- 1. SDK 根目录 ----------
if [ -n "${ANDROID_SDK_ROOT:-}" ]; then
  export ANDROID_HOME="$ANDROID_SDK_ROOT"
elif [ -n "${ANDROID_HOME:-}" ]; then
  export ANDROID_SDK_ROOT="$ANDROID_HOME"
else
  export ANDROID_HOME="/opt/homebrew/share/android-commandlinetools"
  export ANDROID_SDK_ROOT="$ANDROID_HOME"
fi


# ---------- 2. AVD / 用户数据目录 ----------
# 默认值本来就是 ~/.android, 显式写出来便于备份与清理
export ANDROID_USER_HOME="${ANDROID_USER_HOME:-$HOME/.android}"
export ANDROID_AVD_HOME="${ANDROID_AVD_HOME:-$ANDROID_USER_HOME/avd}"


# ---------- 3. PATH ----------
# 按优先级拼接真实存在的目录; 重复 source 也不会重复追加
_android_path=""
for _d in \
  "$ANDROID_HOME/cmdline-tools/latest/bin" \
  "$ANDROID_HOME/platform-tools" \
  "$ANDROID_HOME/emulator"
do
  [ -d "$_d" ] && _android_path="${_android_path:+$_android_path:}$_d"
done

# 最新版 build-tools (aapt2 / apksigner / zipalign ...)
if [ -d "$ANDROID_HOME/build-tools" ]; then
  _android_bt="$(ls -1 "$ANDROID_HOME/build-tools" 2>/dev/null | sort -V | tail -n 1)"
  [ -n "$_android_bt" ] && _android_path="${_android_path:+$_android_path:}$ANDROID_HOME/build-tools/$_android_bt"
fi

case ":$PATH:" in
  *":$ANDROID_HOME/cmdline-tools/latest/bin:"*)
    : # 已经加过了
    ;;
  *)
    [ -n "$_android_path" ] && PATH="$_android_path:$PATH"
    ;;
esac
export PATH
unset _android_path _android_bt _d


# =====================================================================
# 4. 常用命令
# =====================================================================

# sdkmanager 包装: 永远带上正确的 --sdk_root;
# 如果已经 proxy_on (http_proxy/https_proxy 已设置), 顺便把代理显式传给 Java ——
# sdkmanager 是 Java 程序, 不一定会读 http_proxy 环境变量。
sdk() {
  local _p _host _port
  case "${https_proxy:-${http_proxy:-}}" in
    http://*|https://*)
      _p="${https_proxy:-$http_proxy}"
      _host="${_p#*://}"; _host="${_host%%:*}"
      _port="${_p##*:}"; _port="${_port%%/*}"
      command sdkmanager --sdk_root="$ANDROID_HOME" \
        --proxy=http --proxy_host="$_host" --proxy_port="$_port" "$@"
      ;;
    *)
      command sdkmanager --sdk_root="$ANDROID_HOME" "$@"
      ;;
  esac
}

# 接受 SDK license —— AGP 自动下载缺失组件前必须先做这一步
sdk_licenses() { sdk --licenses; }

# 列出已安装的包
sdk_list() { sdk --list_installed; }

# 一次装好常用组件; 需要别的包时自行追加参数
android_setup() {
  sdk "platform-tools" "build-tools;34.0.0" "platforms;android-34" "$@" && sdk_licenses
}

# 环境自检
android_info() {
  echo "ANDROID_HOME      : ${ANDROID_HOME:-<未设置>}"
  echo "ANDROID_SDK_ROOT  : ${ANDROID_SDK_ROOT:-<未设置>}"
  echo "ANDROID_USER_HOME : ${ANDROID_USER_HOME:-<未设置>}"
  echo "ANDROID_AVD_HOME  : ${ANDROID_AVD_HOME:-<未设置>}"
  echo "sdkmanager        : $(command -v sdkmanager || echo '<未找到>')"
  echo "adb               : $(command -v adb || echo '<未找到>')"
  echo "JAVA_HOME         : ${JAVA_HOME:-<未设置>}"
  echo "java              : $(java -version 2>&1 | head -n 1)"

  if [ ! -d "$ANDROID_HOME" ]; then
    echo "!! SDK 根目录不存在: $ANDROID_HOME"
    return 1
  fi
  [ -d "$ANDROID_HOME/cmdline-tools/latest" ] || \
    echo "!! 缺少 cmdline-tools/latest, 请执行: brew install --cask android-commandlinetools"

  echo "--- 已安装内容 ---"
  for _c in cmdline-tools platform-tools build-tools platforms emulator system-images ndk; do
    if [ -d "$ANDROID_HOME/$_c" ]; then
      echo "  $_c: $(ls -1 "$ANDROID_HOME/$_c" 2>/dev/null | tr '\n' ' ')"
    fi
  done
  unset _c
}

# 在当前 Android 项目里生成 local.properties
# (Gradle/AGP 解析顺序: local.properties 的 sdk.dir > ANDROID_HOME > ANDROID_SDK_ROOT;
#  local.properties 是机器相关的, 记得写进 .gitignore)
android_localprops() {
  if [ ! -f settings.gradle ] && [ ! -f settings.gradle.kts ]; then
    echo "请在 Android 项目根目录 (含 settings.gradle) 执行"
    return 1
  fi
  if [ -f local.properties ] && grep -q '^sdk\.dir=' local.properties; then
    echo "已存在: $(grep '^sdk\.dir=' local.properties)"
  elif [ -f local.properties ]; then
    printf 'sdk.dir=%s\n' "$ANDROID_HOME" >> local.properties
    echo "已追加 sdk.dir -> local.properties"
  else
    printf '# 机器相关, 不要提交\nsdk.dir=%s\n' "$ANDROID_HOME" > local.properties
    echo "已创建 local.properties"
  fi
}


# =====================================================================
# 5. JDK 切换 —— 老工程的坑
# =====================================================================
# 全局 JAVA_HOME 是 openjdk 23 (见 ~/.zshrc)。但 AGP 4.x + Gradle 6.x
# (典型: Gradle 6.8.3 + AGP 4.1.2) 只支持 JDK 8~15, 用 23 会直接失败。
# 这种工程需要 JDK 11: brew install openjdk@11  →  android_jdk 11
# 也可以不动 shell, 直接写进项目的 gradle.properties:
#   org.gradle.java.home=/opt/homebrew/opt/openjdk@11/libexec/openjdk.jdk/Contents/Home

# 从 PATH 里移除某个目录
_android_strip_path() {
  local _new="" _p _old_ifs="$IFS"
  IFS=:
  for _p in $PATH; do
    [ "$_p" = "$1" ] || _new="${_new:+$_new:}$_p"
  done
  IFS="$_old_ifs"
  PATH="$_new"
  export PATH
}

android_jdk() {
  local _ver="${1:-17}"
  local _home="/opt/homebrew/opt/openjdk@${_ver}/libexec/openjdk.jdk/Contents/Home"
  if [ ! -d "$_home" ]; then
    echo "找不到 $_home"
    echo "已安装: $(ls -d /opt/homebrew/opt/openjdk* 2>/dev/null | tr '\n' ' ')"
    return 1
  fi
  [ -n "${JAVA_HOME:-}" ] && _android_strip_path "$JAVA_HOME/bin"
  export JAVA_HOME="$_home"
  export PATH="$JAVA_HOME/bin:$PATH"
  java -version
}
