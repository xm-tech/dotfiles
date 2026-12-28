# =================================================================
# ===================== DOTFILES MAKEFILE ======================
# =================================================================

# 定义通用变量
DOTFILES := $(CURDIR)
HOME_DIR := $(HOME)
CONFIG_DIR := $(HOME_DIR)/.config
BACKUP_DIR := $(HOME_DIR)/.dotfiles_backup/$(shell date +%Y%m%d_%H%M%S)
BREWFILE := $(DOTFILES)/Brewfile
BREWFILE_GO := $(DOTFILES)/Brewfile.go

# 需要在主目录创建符号链接的文件列表
# 移除了gitconfig, fzf-git.sh和z.lua，因为它们有特殊处理方式
DOT_FILES := vimrc bashrc zshrc zprofile tmux.conf tigrc aliases.zsh funcs.zsh \
             zinit-load.zsh proxy.zsh android.zsh \
             cht.sh fix_gh_contribution.sh

# zinit 把 ~/.aliases.zsh 等缓存为 $HOME 路径转换后的目录名，如 /Users/x -> Users--x
ZINIT_SNIPPET_USER := $(shell echo $$HOME | sed 's|^/||; s|/|--|g')

# 检查必要的命令是否存在
REQUIRED_COMMANDS := brew git curl vim nc

# =================================================================
# ===================== 主要目标 =================================
# =================================================================

# 默认目标：执行安装
all: install

# 安装目标：创建目录、创建符号链接、创建hushlogin文件、安装TPM
# 注意：check_deps 必须在 brew_bundle 之前，否则 brew 缺失时报错不友好
install: check_deps brew_bundle create_dirs create_symlinks create_hushlogin \
         install_zinit init_starship install_vim_plug setup_vim_modular \
         install_tmux_plugin_manager fix_submodules

# 清理所有创建的符号链接
clean: clean_vim_modular clean_zinit_cache clean_vim_logs
	@echo "Cleaning up symlinks..."
	@for file in $(DOT_FILES); do \
		rm -f "$(HOME_DIR)/.$$file"; \
		echo "Removed symlink: $(HOME_DIR)/.$$file"; \
	done
	rm -f "$(HOME_DIR)/.gitconfig"
	rm -f "$(HOME_DIR)/.fzf-git.sh"
	rm -f "$(HOME_DIR)/.z.lua"
	rm -f "$(CONFIG_DIR)/starship.toml"
	rm -f "$(CONFIG_DIR)/alacritty/alacritty.toml"
	rm -f "$(HOME_DIR)/.vim/coc-settings.json"
	@# 检查并删除可能存在的循环软链接
	@if [ -L "$(DOTFILES)/tmux/plugins/tpm/tpm" ]; then \
		echo "Removing circular symlink $(DOTFILES)/tmux/plugins/tpm/tpm"; \
		rm -f "$(DOTFILES)/tmux/plugins/tpm/tpm"; \
	fi
	rm -f "$(HOME_DIR)/.tmux/plugins/tpm"
	@echo "Removed symlink: $(HOME_DIR)/.tmux/plugins/tpm"
	# rm -f /usr/local/include/{luaconf.h,lauxlib.h,lua.hpp,lualib.h,lua.h}
	@echo "Cleanup complete."

# 清理 zinit 缓存
clean_zinit_cache:
	@echo "Cleaning zinit cache..."
	@for snippet in .aliases.zsh .funcs.zsh .proxy.zsh .fzf-git.sh .git.zsh .z.lua .zsh_private; do \
		rm -rf "$(HOME_DIR)/.local/share/zinit/snippets/$(ZINIT_SNIPPET_USER)/$$snippet"; \
	done
	@echo "Zinit cache cleaned."

# 清理 Vim 日志（默认只保留最近 7 天 / 最多 100 个，但 clean 时全部清掉）
clean_vim_logs:
	@echo "Cleaning Vim logs..."
	@rm -rf "$(HOME_DIR)/.vim/logs"
	@echo "Vim logs cleaned."

# =================================================================
# ===================== 基础设置 =================================
# =================================================================

# 检查依赖
check_deps:
	@echo "Checking dependencies..."
	@for cmd in $(REQUIRED_COMMANDS); do \
		which $$cmd > /dev/null || { echo "Error: $$cmd is required but not installed."; exit 1; }; \
	done
	@echo "All dependencies satisfied."

# 创建必要的目录结构
create_dirs:
	@echo "Creating necessary directories..."
	mkdir -p $(HOME_DIR)/.tmux
	mkdir -p $(HOME_DIR)/.vim/plugin
	mkdir -p $(HOME_DIR)/.vim/autoload
	mkdir -p $(CONFIG_DIR)
	mkdir -p $(CONFIG_DIR)/alacritty
	mkdir -p $(BACKUP_DIR)
	mkdir -p $(HOME_DIR)/.cache/vim
	# 注意：plugin/ 是复制而非符号链接，改动 plugin/ 后需重新执行 make install（或 make setup_vim_modular）
	rsync -a --delete --quiet $(DOTFILES)/plugin/* $(HOME_DIR)/.vim/plugin/

# 创建hushlogin文件（用于禁止登录信息显示）
create_hushlogin:
	@echo "Creating .hushlogin file..."
	touch "$(HOME_DIR)/.hushlogin"

# =================================================================
# ===================== 符号链接 =================================
# =================================================================

# 创建所有符号链接
create_symlinks: dot_symlinks special_symlinks

# 为普通配置文件创建符号链接
dot_symlinks:
	@echo "Creating symlinks for dotfiles..."
	@for file in $(DOT_FILES); do \
		if [ -f "$(HOME_DIR)/.$$file" ] && [ ! -L "$(HOME_DIR)/.$$file" ]; then \
			echo "Backing up existing $(HOME_DIR)/.$$file to $(BACKUP_DIR)/"; \
			mkdir -p "$(BACKUP_DIR)"; \
			cp "$(HOME_DIR)/.$$file" "$(BACKUP_DIR)/"; \
		fi; \
		ln -sf "$(DOTFILES)/$$file" "$(HOME_DIR)/.$$file"; \
		echo "Created symlink: $(HOME_DIR)/.$$file -> $(DOTFILES)/$$file"; \
	done

# 创建特殊文件的符号链接
special_symlinks:
	@echo "Creating symlinks for special files..."
	
	@# gitconfig
	@if [ -f "$(HOME_DIR)/.gitconfig" ] && [ ! -L "$(HOME_DIR)/.gitconfig" ]; then \
		echo "Backing up existing $(HOME_DIR)/.gitconfig to $(BACKUP_DIR)/"; \
		mkdir -p "$(BACKUP_DIR)"; \
		cp "$(HOME_DIR)/.gitconfig" "$(BACKUP_DIR)/"; \
	fi
	ln -sf "$(DOTFILES)/gitconfig-xm-tech" "$(HOME_DIR)/.gitconfig"
	@echo "Created symlink: $(HOME_DIR)/.gitconfig -> $(DOTFILES)/gitconfig-xm-tech"
	
	@# fzf-git.sh
	@if [ -f "$(HOME_DIR)/.fzf-git.sh" ] && [ ! -L "$(HOME_DIR)/.fzf-git.sh" ]; then \
		echo "Backing up existing $(HOME_DIR)/.fzf-git.sh to $(BACKUP_DIR)/"; \
		mkdir -p "$(BACKUP_DIR)"; \
		cp "$(HOME_DIR)/.fzf-git.sh" "$(BACKUP_DIR)/"; \
	fi
	ln -sf "$(DOTFILES)/fzf-git.sh/fzf-git.sh" "$(HOME_DIR)/.fzf-git.sh"
	@echo "Created symlink: $(HOME_DIR)/.fzf-git.sh -> $(DOTFILES)/fzf-git.sh/fzf-git.sh"
	
	@# z.lua
	@if [ -f "$(HOME_DIR)/.z.lua" ] && [ ! -L "$(HOME_DIR)/.z.lua" ]; then \
		echo "Backing up existing $(HOME_DIR)/.z.lua to $(BACKUP_DIR)/"; \
		mkdir -p "$(BACKUP_DIR)"; \
		cp "$(HOME_DIR)/.z.lua" "$(BACKUP_DIR)/"; \
	fi
	ln -sf "$(DOTFILES)/z.lua/z.lua" "$(HOME_DIR)/.z.lua"
	@echo "Created symlink: $(HOME_DIR)/.z.lua -> $(DOTFILES)/z.lua/z.lua"
	
	@# starship.toml
	@if [ -f "$(CONFIG_DIR)/starship.toml" ] && [ ! -L "$(CONFIG_DIR)/starship.toml" ]; then \
		echo "Backing up existing $(CONFIG_DIR)/starship.toml to $(BACKUP_DIR)/"; \
		mkdir -p "$(BACKUP_DIR)"; \
		cp "$(CONFIG_DIR)/starship.toml" "$(BACKUP_DIR)/"; \
	fi
	ln -sf "$(DOTFILES)/starship.toml" "$(CONFIG_DIR)/starship.toml"
	@echo "Created symlink: $(CONFIG_DIR)/starship.toml -> $(DOTFILES)/starship.toml"

	@# alacritty
	@if [ -f "$(CONFIG_DIR)/alacritty/alacritty.toml" ] && [ ! -L "$(CONFIG_DIR)/alacritty/alacritty.toml" ]; then \
		echo "Backing up existing $(CONFIG_DIR)/alacritty/alacritty.toml to $(BACKUP_DIR)/"; \
		mkdir -p "$(BACKUP_DIR)"; \
		cp "$(CONFIG_DIR)/alacritty/alacritty.toml" "$(BACKUP_DIR)/"; \
	fi
	@mkdir -p "$(CONFIG_DIR)/alacritty"
	ln -sf "$(DOTFILES)/alacritty.toml" "$(CONFIG_DIR)/alacritty/alacritty.toml"
	@echo "Created symlink: $(CONFIG_DIR)/alacritty/alacritty.toml -> $(DOTFILES)/alacritty.toml"
	
	@# coc-settings.json
	@if [ -f "$(HOME_DIR)/.vim/coc-settings.json" ] && [ ! -L "$(HOME_DIR)/.vim/coc-settings.json" ]; then \
		echo "Backing up existing $(HOME_DIR)/.vim/coc-settings.json to $(BACKUP_DIR)/"; \
		mkdir -p "$(BACKUP_DIR)"; \
		cp "$(HOME_DIR)/.vim/coc-settings.json" "$(BACKUP_DIR)/"; \
	fi
	ln -sf "$(DOTFILES)/coc-settings.json" "$(HOME_DIR)/.vim/coc-settings.json"
	@echo "Created symlink: $(HOME_DIR)/.vim/coc-settings.json -> $(DOTFILES)/coc-settings.json"

# =================================================================
# ===================== Git 配置 =================================
# =================================================================

# 说明：commit.template 与 core.editor 直接写在 gitconfig-xm-tech 中。
# 不再用 `git config --global` 写入——那会经由 ~/.gitconfig 符号链接
# 改写被跟踪的 gitconfig-xm-tech（每次 make install 弄脏工作树）。

# =================================================================
# ===================== Vim 配置 =================================
# =================================================================

# 安装vim-plug插件管理器
install_vim_plug:
	@echo "Installing vim-plug..."
	@mkdir -p $(HOME_DIR)/.vim/autoload/ && \cp -f $(DOTFILES)/plug.vim $(HOME_DIR)/.vim/autoload/plug.vim

# 更新vim-plug插件管理器（同时更新仓库内副本与 ~/.vim/autoload）
update_vim_plug:
	@echo "Updating vim-plug..."
	@curl -fsSL https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim -o /tmp/plug.vim.new || \
		{ echo "Error downloading vim-plug. Trying alternative URL..."; \
		  curl -fsSL https://cdn.jsdelivr.net/gh/junegunn/vim-plug/plug.vim -o /tmp/plug.vim.new || \
		  { echo "Failed to install vim-plug"; rm -f /tmp/plug.vim.new; exit 1; }; \
		}
	@mv /tmp/plug.vim.new "$(DOTFILES)/plug.vim"
	@cp -f "$(DOTFILES)/plug.vim" "$(HOME_DIR)/.vim/autoload/plug.vim"
	@echo "vim-plug updated in repo and ~/.vim/autoload (remember to commit plug.vim)."

# 设置vim模块化配置
setup_vim_modular:
	@echo "Setting up modular Vim configuration..."
	@mkdir -p $(HOME_DIR)/.vim/config
	@for file in basic.vim filetypes.vim statusline.vim mappings.vim plugins.vim performance.vim logging.vim; do \
		if [ -f "$(HOME_DIR)/.vim/config/$$file" ] && [ ! -L "$(HOME_DIR)/.vim/config/$$file" ]; then \
			echo "Backing up existing $(HOME_DIR)/.vim/config/$$file to $(BACKUP_DIR)/"; \
			mkdir -p "$(BACKUP_DIR)/vim/config"; \
			cp "$(HOME_DIR)/.vim/config/$$file" "$(BACKUP_DIR)/vim/config/"; \
		fi; \
		ln -sf "$(DOTFILES)/vim/config/$$file" "$(HOME_DIR)/.vim/config/$$file"; \
		echo "Created symlink: $(HOME_DIR)/.vim/config/$$file -> $(DOTFILES)/vim/config/$$file"; \
	done
	@echo "Modular Vim configuration installed."

# 清理vim模块化配置
clean_vim_modular:
	@echo "Cleaning up modular Vim configuration..."
	@for file in basic.vim filetypes.vim statusline.vim mappings.vim plugins.vim performance.vim logging.vim; do \
		rm -f "$(HOME_DIR)/.vim/config/$$file"; \
		echo "Removed symlink: $(HOME_DIR)/.vim/config/$$file"; \
	done
	@echo "Modular Vim configuration cleanup complete."

# =================================================================
# ===================== Tmux 配置 =================================
# =================================================================

# 安装 Tmux Plugin Manager (TPM)
# 仓库里有 submodule 时链接到仓库；否则直接 clone 到 ~/.tmux/plugins/tpm（不污染仓库）
install_tmux_plugin_manager:
	@echo "Installing Tmux Plugin Manager (TPM)..."
	@mkdir -p "$(HOME_DIR)/.tmux/plugins"
	@if [ -d "$(DOTFILES)/tmux/plugins/tpm" ]; then \
		echo "Using TPM submodule at $(DOTFILES)/tmux/plugins/tpm"; \
		if [ -L "$(DOTFILES)/tmux/plugins/tpm/tpm" ]; then \
			echo "Removing circular symlink $(DOTFILES)/tmux/plugins/tpm/tpm"; \
			rm -f "$(DOTFILES)/tmux/plugins/tpm/tpm"; \
		fi; \
		if [ -d "$(HOME_DIR)/.tmux/plugins/tpm" ] && [ ! -L "$(HOME_DIR)/.tmux/plugins/tpm" ]; then \
			echo "Backing up existing $(HOME_DIR)/.tmux/plugins/tpm to $(BACKUP_DIR)/"; \
			mkdir -p "$(BACKUP_DIR)/tmux/plugins"; \
			cp -r "$(HOME_DIR)/.tmux/plugins/tpm" "$(BACKUP_DIR)/tmux/plugins/"; \
			rm -rf "$(HOME_DIR)/.tmux/plugins/tpm"; \
		fi; \
		ln -sf "$(DOTFILES)/tmux/plugins/tpm" "$(HOME_DIR)/.tmux/plugins/tpm"; \
	else \
		if [ ! -d "$(HOME_DIR)/.tmux/plugins/tpm" ]; then \
			git clone https://github.com/tmux-plugins/tpm "$(HOME_DIR)/.tmux/plugins/tpm" || \
			{ echo "Error cloning TPM. Trying alternative URL..."; \
			  git clone https://gitee.com/mirrors/tpm.git "$(HOME_DIR)/.tmux/plugins/tpm" || \
			  { echo "Failed to install TPM"; exit 1; }; \
			}; \
		fi; \
	fi
	@echo "TPM installed successfully."
	@echo "To install tmux plugins, start tmux and press prefix + I (capital I)."

# =================================================================
# ===================== Shell 配置 ================================
# =================================================================

# 安装zinit插件管理器
install_zinit:
	@echo "Installing zinit..."
	mkdir -p "$(HOME_DIR)/.local/share/zinit" && chmod g-rwX "$(HOME_DIR)/.local/share/zinit"
	if [ ! -f "$(HOME_DIR)/.local/share/zinit/zinit.git/zinit.zsh" ]; then \
		git clone https://github.com/zdharma-continuum/zinit "$(HOME_DIR)/.local/share/zinit/zinit.git" || \
		{ echo "Error cloning zinit. Trying alternative URL..."; \
		  git clone https://gitee.com/mirrors/zinit.git "$(HOME_DIR)/.local/share/zinit/zinit.git" || \
		  { echo "Failed to install zinit"; exit 1; }; \
		}; \
	else \
		echo "zinit already installed."; \
	fi

# 初始化starship提示符
init_starship:
	@echo "Initializing starship prompt..."
	mkdir -p "$(CONFIG_DIR)"
	ln -sf "$(DOTFILES)/starship.toml" "$(CONFIG_DIR)/starship.toml"
	@echo "Starship prompt initialized."

# =================================================================
# ===================== 网络和工具 ================================
# =================================================================

# 检查并修复 git 子模块状态
fix_submodules:
	@echo "Checking and fixing git submodules..."
	@for submodule in $$(git submodule status | awk '{print $$2}'); do \
		echo "Checking $$submodule..."; \
		if [ -L "$$submodule/$$submodule" ]; then \
			echo "Removing circular symlink in $$submodule"; \
			rm -f "$$submodule/$$submodule"; \
		fi; \
	done
	git submodule sync --recursive
	git submodule update --init --recursive
	@echo "Git submodules fixed."

# =================================================================
# ===================== Homebrew 包管理 ===========================
# =================================================================

# 导出Homebrew包列表（自动拆分为 Brewfile 与 Brewfile.go）
bundle_dump:
	@echo "Dumping Homebrew packages..."
	@bash $(DOTFILES)/scripts/brew_dump.sh

# 安装 Brewfile 中的 tap/brew/cask/vscode 包（不升级已安装版本）
bundle:
	@echo "Installing packages from Brewfile..."
	@brew bundle install --no-upgrade --file $(BREWFILE)

# 安装 Brewfile.go 中的 go 工具（需要联网访问 proxy.golang.org）
bundle_go:
	@echo "Installing go tools from Brewfile.go..."
	@brew bundle install --no-upgrade --file $(BREWFILE_GO)

# 一次安装全部（Brewfile + Brewfile.go）
bundle_all: bundle bundle_go

# 检查 Brewfile 与实机差异（只查缺包，不联网、不看版本）
bundle_check:
	@echo "Checking installed packages against Brewfile..."
	@bash $(DOTFILES)/scripts/brew_check.sh

# install 的依赖：默认自动安装 Brewfile + Brewfile.go；SKIP_BREW=1 可跳过
brew_bundle:
ifeq ($(SKIP_BREW),1)
	@echo "SKIP_BREW=1: skipping Homebrew packages"
else
	@$(MAKE) bundle_all
endif

# 升级 formula、cask 与 go 工具
brew-upgrade:
	@echo "Upgrading Homebrew formulae..."
	@brew upgrade
	@echo "Upgrading casks..."
	@brew upgrade --cask
	@echo "Upgrading go tools from Brewfile.go..."
	@$(MAKE) bundle_go

# 清理旧版本、缓存与不再依赖的包
brew-cleanup:
	@echo "Cleaning up old versions and cache..."
	@brew cleanup -s
	@echo "Removing unused dependencies..."
	@brew autoremove

# 查看 Homebrew 状态：版本、过期包、Brewfile 差异、可清理空间
brew-status:
	@echo "== Homebrew =="
	@brew --version
	@echo ""
	@echo "== Outdated formulae / casks =="
	@brew outdated || true
	@echo ""
	@echo "== Brewfile 与实机差异 =="
	@bash $(DOTFILES)/scripts/brew_check.sh || true
	@echo ""
	@echo "== 可清理空间预估 =="
	@brew cleanup -n 2>/dev/null | tail -n 5 || true

# =================================================================
# ===================== 系统工具安装 ===============================
# =================================================================

# 检查依赖
check_deps_full:
	@echo "Running dependency check..."
	@bash $(DOTFILES)/scripts/check_deps.sh

# 检查配置文件语法
check_syntax:
	@echo "Checking configuration syntax..."
	@bash $(DOTFILES)/scripts/check_syntax.sh

# 性能基准测试
benchmark:
	@echo "Running performance benchmark..."
	@bash $(DOTFILES)/scripts/benchmark.sh

# =================================================================
# ===================== 帮助信息 =================================
# =================================================================

# 定义颜色代码
BOLD := \033[1m
RESET := \033[0m
BLUE := \033[34m
GREEN := \033[32m
YELLOW := \033[33m
CYAN := \033[36m
MAGENTA := \033[35m
RED := \033[31m

# 显示帮助信息
help:
	@echo "$(BOLD)Available targets:$(RESET)"
	@echo ""
	@echo "$(BLUE)$(BOLD)主要目标:$(RESET)"
	@echo "  $(GREEN)all$(RESET)               - Default target, same as 'install'"
	@echo "  $(GREEN)install$(RESET)           - Install all dotfiles and configurations"
	@echo "  $(GREEN)clean$(RESET)             - Remove all created symlinks"
	@echo ""
	@echo "$(BLUE)$(BOLD)基础设置:$(RESET)"
	@echo "  $(GREEN)check_deps$(RESET)        - Check for required dependencies"
	@echo "  $(GREEN)create_dirs$(RESET)       - Create necessary directories"
	@echo "  $(GREEN)create_hushlogin$(RESET)  - Create .hushlogin file"
	@echo ""
	@echo "$(BLUE)$(BOLD)符号链接:$(RESET)"
	@echo "  $(GREEN)create_symlinks$(RESET)   - Create symlinks for dotfiles"
	@echo "  $(GREEN)dot_symlinks$(RESET)      - Create symlinks for regular dotfiles"
	@echo "  $(GREEN)special_symlinks$(RESET)  - Create symlinks for special files"
	@echo ""
	@echo "$(BLUE)$(BOLD)Git 配置:$(RESET)"
	@echo "  $(GREEN)fix_submodules$(RESET)    - Check and fix git submodules"
	@echo ""
	@echo "$(BLUE)$(BOLD)Vim 配置:$(RESET)"
	@echo "  $(GREEN)install_vim_plug$(RESET)  - Install vim-plug plugin manager"
	@echo "  $(GREEN)setup_vim_modular$(RESET) - Set up modular Vim configuration"
	@echo "  $(GREEN)clean_vim_modular$(RESET) - Remove modular Vim configuration symlinks"
	@echo "  $(GREEN)clean_vim_logs$(RESET)    - Remove Vim logs"
	@echo ""
	@echo "$(BLUE)$(BOLD)Tmux 配置:$(RESET)"
	@echo "  $(GREEN)install_tmux_plugin_manager$(RESET) - Install Tmux Plugin Manager (TPM)"
	@echo ""
	@echo "$(BLUE)$(BOLD)Shell 配置:$(RESET)"
	@echo "  $(GREEN)install_zinit$(RESET)     - Install zinit plugin manager"
	@echo "  $(GREEN)init_starship$(RESET)     - Initialize starship prompt"
	@echo ""
	@echo "$(BLUE)$(BOLD)Homebrew 包管理:$(RESET)"
	@echo "  $(GREEN)bundle$(RESET)            - Install packages from Brewfile"
	@echo "  $(GREEN)bundle_go$(RESET)         - Install go tools from Brewfile.go"
	@echo "  $(GREEN)bundle_all$(RESET)        - Install Brewfile + Brewfile.go"
	@echo "  $(GREEN)bundle_check$(RESET)      - Check Brewfile against installed packages (offline)"
	@echo "  $(GREEN)bundle_dump$(RESET)       - Dump installed packages into Brewfile/Brewfile.go"
	@echo "  $(GREEN)brew-upgrade$(RESET)      - Upgrade formulae, casks and go tools"
	@echo "  $(GREEN)brew-cleanup$(RESET)      - Clean old versions/cache and unused deps"
	@echo "  $(GREEN)brew-status$(RESET)       - Show outdated packages, Brewfile diff, cleanup estimate"
	@echo ""
	@echo "$(BLUE)$(BOLD)系统工具安装:$(RESET)"
	@echo "  $(GREEN)check_deps_full$(RESET)   - Run full dependency check"
	@echo "  $(GREEN)check_syntax$(RESET)      - Check config file syntax"
	@echo "  $(GREEN)benchmark$(RESET)         - Run startup performance benchmark"

# 声明伪目标（不创建实际文件的目标）
.PHONY: all clean install check_deps check_deps_full check_syntax benchmark bundle bundle_go bundle_all bundle_check bundle_dump \
        brew_bundle brew-upgrade brew-cleanup brew-status create_dirs create_symlinks \
        dot_symlinks special_symlinks create_hushlogin \
        install_vim_plug update_vim_plug install_zinit init_starship \
        help setup_vim_modular clean_vim_modular clean_vim_logs \
        install_tmux_plugin_manager fix_submodules \
        clean_zinit_cache
