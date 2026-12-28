" =====================================================
" ===================== PERFORMANCE OPTIMIZATIONS ======================

" Disable unnecessary features
set nobackup
set noswapfile
set nowritebackup

" 持久化 undo：所有文件启用，undo 文件放在 ~/.cache/vim（由 make install 创建）
" 注意：原实现依赖启动时的 expand("%") 判断，无参数启动时会误判，已移除
if has('persistent_undo')
  set undofile
  set undodir=~/.cache/vim
endif

" Use a more efficient regex engine
set regexpengine=1

" Optimize updatetime based on environment
if exists('$TMUX')
  set updatetime=1000
else
  set updatetime=300
endif

" 大文件优化：只对当前 buffer 生效
" 注意：不要用全局 eventignore+=FileType，它会吞掉后续所有 buffer 的 FileType 事件
augroup performance_large_file
  autocmd!
  autocmd BufReadPre * if getfsize(expand('%')) > 500000
        \ | let b:large_file = 1
        \ | let b:coc_enabled = 0
        \ | setlocal noundofile nowritebackup
        \ | endif
  autocmd BufWinEnter * if get(b:, 'large_file', 0) && &syntax !=# 'OFF'
        \ | setlocal syntax=OFF
        \ | endif
augroup END

" Optimize syntax highlighting
syntax sync minlines=64
set synmaxcol=128

" Disable certain features of coc.nvim that might cause slowdowns
let g:coc_disable_startup_warning = 1
let g:coc_filetype_map = {'markdown.mdx': 'markdown'}
let g:coc_node_args = ['--max-old-space-size=2048']


" 优化 gutentags
" 禁用 gutentags 自动加载 gtags 数据库的行为
let g:gutentags_auto_add_gtags_cscope = 0
"Change focus to quickfix window after search (optional).
let g:gutentags_plus_switch = 1
"Enable advanced commands: GutentagsToggleTrace, etc.
let g:gutentags_define_advanced_commands = 1
let g:gutentags_trace = 0


let g:gutentags_ctags_exclude = [
      \ '*.git', '*.svg', '*.hg', '*.project', '*.root',
      \ 'dist',
      \ '*sites/*/files/*',
      \ 'bin',
      \ 'node_modules',
      \ 'bower_components',
      \ 'cache',
      \ 'compiled',
      \ 'docs',
      \ 'example',
      \ 'bundle',
      \ 'vendor',
      \ '*.md',
      \ '*-lock.json',
      \ '*.lock',
      \ '*bundle*.js',
      \ '*build*.js',
      \ '.*rc*',
      \ '*.json',
      \ '*.min.*',
      \ '*.map',
      \ '*.bak',
      \ '*.zip',
      \ '*.pyc',
      \ '*.class',
      \ '*.sln',
      \ '*.Master',
      \ '*.csproj',
      \ '*.tmp',
      \ '*.csproj.user',
      \ '*.cache',
      \ '*.pdb',
      \ 'tags*',
      \ 'cscope.*',
      \ '*.css',
      \ '*.less',
      \ '*.scss',
      \ '*.exe', '*.dll',
      \ '*.mp3', '*.ogg', '*.flac',
      \ '*.swp', '*.swo',
      \ '*.bmp', '*.gif', '*.ico', '*.jpg', '*.png',
      \ '*.rar', '*.zip', '*.tar', '*.tar.gz', '*.tar.xz', '*.tar.bz2',
      \ '*.pdf', '*.doc', '*.docx', '*.ppt', '*.pptx',
      \ ]


" Optimize LeaderF
let g:Lf_MruMaxFiles = 50
let g:Lf_UseVersionControlTool = 0
let g:Lf_UseMemoryCache = 0
let g:Lf_UseCache = 0
let g:Lf_MaxCount = 1000

" Disable certain vim-go features that might be slow
let g:go_highlight_types = 0
let g:go_highlight_fields = 0
let g:go_highlight_functions = 0
let g:go_highlight_function_calls = 0
let g:go_highlight_operators = 0
let g:go_highlight_extra_types = 0
let g:go_highlight_build_constraints = 0
let g:go_highlight_generate_tags = 0
let g:go_auto_type_info = 0
let g:go_auto_sameids = 0

" Disable markdown folding which can be slow
let g:vim_markdown_folding_disabled = 1

" tmux specific optimizations - avoid duplicate settings with basic.vim
if exists('$TMUX')
  " Only set ttymouse if not already set in basic.vim
  if !exists('&ttymouse')
    set ttymouse=sgr
  endif
  
  set ttimeoutlen=10
  set lazyredraw
  set nomodeline
  set noshowcmd
  
  " Disable certain visual effects in tmux
  set nocursorline
  set nocursorcolumn
  set norelativenumber
endif

" Add command to quickly disable features when vim becomes slow
function! s:DisableCoc()
  let g:coc_enabled = 0
  if exists(':CocDisable') == 2
    silent! CocDisable
  endif
endfunction

command! LightMode call s:EnableLightMode()
function! s:EnableLightMode()
  call s:DisableCoc()
  syntax off
  set lazyredraw
  set nocursorline
  set nocursorcolumn
  set norelativenumber
  set noshowcmd
  set noruler
  set noincsearch
  set complete-=i
  set complete-=t
  set foldmethod=manual
  echo "Light mode enabled - performance optimized"
endfunction

" Enhanced performance mode with 3 levels
command! TogglePerformanceMode call s:TogglePerformanceMode()
function! s:TogglePerformanceMode()
  if !exists('g:performance_mode_level')
    let g:performance_mode_level = 0
  endif

  let g:performance_mode_level = (g:performance_mode_level + 1) % 3

  if g:performance_mode_level == 0
    " Normal mode
    let g:coc_enabled = 1
    syntax on
    set showcmd
    set cursorline
    set cursorcolumn
    set relativenumber
    set nolazyredraw
    echo "Performance mode: Normal"
  elseif g:performance_mode_level == 1
    " Light mode
    let g:coc_enabled = 1
    syntax on
    set showcmd
    set nocursorline
    set nocursorcolumn
    set norelativenumber
    set lazyredraw
    echo "Performance mode: Light"
  else
    " Heavy mode
    call s:DisableCoc()
    syntax off
    set noshowcmd
    set nocursorline
    set nocursorcolumn
    set norelativenumber
    set lazyredraw
    echo "Performance mode: Heavy"
  endif
endfunction
