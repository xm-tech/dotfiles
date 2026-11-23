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
REQUIRED_COMMANDS := git curl vim nc

# =================================================================
# ===================== 主要目标 =================================
# =================================================================

# 默认目标：执行安装
all: install

# 安装目标：创建目录、创建符号链接、设置git、创建hushlogin文件、安装TPM
install: brew_bundle check_deps create_dirs git_setup create_symlinks create_hushlogin \
         install_zinit init_starship install_vim_plug setup_vim_modular \
         install_tmux_plugin_manager fix_submodules install_fy

# 清理所有创建的符号链接
clean: clean_vim_modular clean_zinit_cache
	@echo "Cleaning up symlinks..."
	@for file in $(DOT_FILES); do \
		rm -f "$(HOME_DIR)/.$$file"; \
		echo "Removed symlink: $(HOME_DIR)/.$$file"; \
	done
	rm -f "$(HOME_DIR)/.gitconfig"
	rm -f "$(HOME_DIR)/.fzf-git.sh"
	rm -f "$(HOME_DIR)/.z.lua"
	rm -f "$(CONFIG_DIR)/starship.toml"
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
	@rm -rf "$(HOME_DIR)/.local/share/zinit/snippets/$(ZINIT_SNIPPET_USER)/.aliases.zsh"
	@rm -rf "$(HOME_DIR)/.local/share/zinit/snippets/$(ZINIT_SNIPPET_USER)/.funcs.zsh"
	@rm -rf "$(HOME_DIR)/.local/share/zinit/snippets/$(ZINIT_SNIPPET_USER)/.proxy.zsh"
	@echo "Zinit cache cleaned."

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
	mkdir -p $(BACKUP_DIR)
	mkdir -p $(HOME_DIR)/.cache/vim
	# 注意：plugin/ 是复制而非符号链接，改动 plugin/ 后需重新执行 make install（或 make setup_vim_modular）
	rsync -avz --progress --delete $(DOTFILES)/plugin/* ~/.vim/plugin/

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

# 设置git配置
git_setup:
	@echo "Setting up git configuration..."
	git config --global --unset-all commit.template || true
	git config --global commit.template "$(DOTFILES)/git.commit.template"
	git config --global --unset-all core.editor || true
	git config --global core.editor vim
	@echo "Git configuration complete."

# =================================================================
# ===================== Vim 配置 =================================
# =================================================================

# 安装vim-plug插件管理器
install_vim_plug:
	@echo "Installing vim-plug..."
	@mkdir -p $(HOME_DIR)/.vim/autoload/ && \cp -f $(DOTFILES)/plug.vim $(HOME_DIR)/.vim/autoload/plug.vim

# 更新vim-plug插件管理器
update_vim_plug:
	@echo "Installing vim-plug..."
	curl -fLo ~/.vim/autoload/plug.vim --create-dirs \
		https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim || \
		{ echo "Error downloading vim-plug. Trying alternative URL..."; \
		  curl -fLo ~/.vim/autoload/plug.vim --create-dirs \
		  https://cdn.jsdelivr.net/gh/junegunn/vim-plug/plug.vim || \
		  { echo "Failed to install vim-plug"; exit 1; }; \
		}
	# 当前目录备份1份
	@\cp -f ~/.vim/autoload/plug.vim .
	@echo "vim-plug installed successfully."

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
install_tmux_plugin_manager:
	@echo "Installing Tmux Plugin Manager (TPM)..."
	@mkdir -p "$(DOTFILES)/tmux/plugins"
	@mkdir -p "$(HOME_DIR)/.tmux/plugins"
	@if [ ! -d "$(DOTFILES)/tmux/plugins/tpm" ]; then \
		git clone https://github.com/tmux-plugins/tpm "$(DOTFILES)/tmux/plugins/tpm" || \
		{ echo "Error cloning TPM. Trying alternative URL..."; \
		  git clone https://gitee.com/mirrors/tpm.git "$(DOTFILES)/tmux/plugins/tpm" || \
		  { echo "Failed to install TPM"; exit 1; }; \
		}; \
	fi
	@# 检查并删除可能存在的循环软链接
	@if [ -L "$(DOTFILES)/tmux/plugins/tpm/tpm" ]; then \
		echo "Removing circular symlink $(DOTFILES)/tmux/plugins/tpm/tpm"; \
		rm -f "$(DOTFILES)/tmux/plugins/tpm/tpm"; \
	fi
	@if [ -d "$(HOME_DIR)/.tmux/plugins/tpm" ] && [ ! -L "$(HOME_DIR)/.tmux/plugins/tpm" ]; then \
		echo "Backing up existing $(HOME_DIR)/.tmux/plugins/tpm to $(BACKUP_DIR)/"; \
		mkdir -p "$(BACKUP_DIR)/tmux/plugins"; \
		cp -r "$(HOME_DIR)/.tmux/plugins/tpm" "$(BACKUP_DIR)/tmux/plugins/"; \
		rm -rf "$(HOME_DIR)/.tmux/plugins/tpm"; \
	fi
	ln -sf "$(DOTFILES)/tmux/plugins/tpm" "$(HOME_DIR)/.tmux/plugins/tpm"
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

# 重新加载zsh配置
reload_zsh:
	@echo "To reload zsh configuration, please run: source ~/.zshrc"

# 重新加载zsh函数路径
reload_fpath:
	@echo "Reloading zsh function path..."
	rm -f ~/.zcompdump || true
	compinit || true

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
	git submodule deinit -f --all
	git submodule update --init --recursive
	@echo "Git submodules fixed."

# 修复githubusercontent访问问题
fix_ghusercontent:
	@echo "Checking GitHub raw content access..."
	if ! grep -q "raw.githubusercontent.com" /etc/hosts; then \
		echo "Adding raw.githubusercontent.com to /etc/hosts..."; \
		sudo sh -c 'echo "199.232.68.133 raw.githubusercontent.com" >> /etc/hosts'; \
		echo "Added raw.githubusercontent.com to /etc/hosts."; \
	else \
		echo "raw.githubusercontent.com already in /etc/hosts."; \
	fi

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

# 安装fy命令到用户本地bin目录（如果存在）
install_fy:
	@echo "Checking if fy command exists..."
	@if [ -f "$(HOME)/c/fy/bin/fy" ]; then \
		echo "Installing fy command to ~/.local/bin..."; \
		mkdir -p "$(HOME)/.local/bin"; \
		ln -sf "$(HOME)/c/fy/bin/fy" "$(HOME)/.local/bin/fy"; \
		echo "fy command installed successfully. You can now use 'fy' anywhere."; \
	else \
		echo "Warning: fy command not found at $(HOME)/c/fy/bin/fy"; \
		echo "Skipping fy installation."; \
	fi

# 安装 mermaid-cli (用于生成架构图)
install_mermaid_cli:
	@if command -v mmdc >/dev/null 2>&1; then \
		echo "mermaid-cli already installed, skipping..."; \
	else \
		echo "Installing mermaid-cli..."; \
		echo "registry=https://registry.npmmirror.com" > ~/.npmrc; \
		echo "puppeteer_skip_chromium_download=true" >> ~/.npmrc; \
		if ! command -v yarn >/dev/null 2>&1; then \
			echo "Installing yarn..."; \
			npm install -g yarn; \
		fi; \
		yarn global add @mermaid-js/mermaid-cli@8.14.0; \
		if ! grep -q "opt/homebrew/bin" ~/.zshrc; then \
			echo 'export PATH="/opt/homebrew/bin:$$PATH"' >> ~/.zshrc; \
			echo "Added homebrew bin to PATH in ~/.zshrc"; \
		fi; \
		if ! grep -q "PUPPETEER_EXECUTABLE_PATH" ~/.zshrc; then \
			echo 'export PUPPETEER_EXECUTABLE_PATH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"' >> ~/.zshrc; \
			echo "Added Chrome path to ~/.zshrc"; \
		fi; \
		echo "mermaid-cli installed successfully!"; \
		echo "Usage: mmdc -i input.md -o output.svg"; \
		echo "Note: Restart terminal or run 'source ~/.zshrc' to use mmdc command"; \
	fi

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
	@echo "  $(GREEN)git_setup$(RESET)         - Set up git configuration"
	@echo "  $(GREEN)fix_submodules$(RESET)    - Check and fix git submodules"
	@echo ""
	@echo "$(BLUE)$(BOLD)Vim 配置:$(RESET)"
	@echo "  $(GREEN)install_vim_plug$(RESET)  - Install vim-plug plugin manager"
	@echo "  $(GREEN)setup_vim_modular$(RESET) - Set up modular Vim configuration"
	@echo "  $(GREEN)clean_vim_modular$(RESET) - Remove modular Vim configuration symlinks"
	@echo ""
	@echo "$(BLUE)$(BOLD)Tmux 配置:$(RESET)"
	@echo "  $(GREEN)install_tmux_plugin_manager$(RESET) - Install Tmux Plugin Manager (TPM)"
	@echo ""
	@echo "$(BLUE)$(BOLD)Shell 配置:$(RESET)"
	@echo "  $(GREEN)install_zinit$(RESET)     - Install zinit plugin manager"
	@echo "  $(GREEN)init_starship$(RESET)     - Initialize starship prompt"
	@echo "  $(GREEN)reload_zsh$(RESET)        - Instructions to reload zsh configuration"
	@echo "  $(GREEN)reload_fpath$(RESET)      - Reload zsh function path"
	@echo ""
	@echo "$(BLUE)$(BOLD)网络和工具:$(RESET)"
	@echo "  $(GREEN)fix_ghusercontent$(RESET) - Fix GitHub raw content access"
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
	@echo "  $(GREEN)install_fy$(RESET)        - Install fy command to system path (if exists)"
	@echo "  $(GREEN)install_mermaid_cli$(RESET) - Install mermaid-cli for generating diagrams"

# 声明伪目标（不创建实际文件的目标）
.PHONY: all clean install check_deps check_deps_full check_syntax benchmark bundle bundle_go bundle_all bundle_check bundle_dump \
        brew_bundle brew-upgrade brew-cleanup brew-status create_dirs create_symlinks \
        dot_symlinks special_symlinks git_setup create_hushlogin fix_ghusercontent \
        install_vim_plug install_zinit init_starship \
        reload_zsh reload_fpath help setup_vim_modular clean_vim_modular \
        install_tmux_plugin_manager fix_submodules install_fy install_mermaid_cli \
        clean_zinit_cache
