#!/usr/bin/env zsh

virtualenv-activate() {
  if [[ -f ./.venv/bin/activate ]]; then
    source ./.venv/bin/activate
  else
    echo "No virtualenv is found." >&2
  fi
}

pvim() {
  local neovide=0 session_file="" rc_file=""
  [[ "$1" == -Neovide ]] && { neovide=1; shift; }

  [[ -f session.vim ]] && session_file="session.vim"
  [[ -f session.nvim ]] && session_file="session.nvim"
  [[ -f .nvimrc ]] && rc_file=".nvimrc"
  [[ -f .nvim.lua ]] && rc_file=".nvim.lua"

  if (( neovide )); then
    if [[ -n "$session_file" && -n "$rc_file" ]]; then
      AW_AUTO_SESSION=1 command neovide --fork --no-tabs -- -S "$rc_file" -S "$session_file"
    elif [[ -n "$session_file" ]]; then
      AW_AUTO_SESSION=1 command neovide --fork --no-tabs -- -S "$session_file"
    elif [[ -n "$rc_file" ]]; then
      AW_AUTO_SESSION=1 command neovide --fork --no-tabs -- -S "$rc_file"
    else
      AW_AUTO_SESSION=1 command neovide --fork --no-tabs
    fi
  else
    if [[ -n "$session_file" && -n "$rc_file" ]]; then
      AW_AUTO_SESSION=1 command nvim -S "$rc_file" -S "$session_file" '+let $AW_AUTO_SESSION=1'
    elif [[ -n "$session_file" ]]; then
      AW_AUTO_SESSION=1 command nvim -S "$session_file" '+let $AW_AUTO_SESSION=1'
    elif [[ -n "$rc_file" ]]; then
      AW_AUTO_SESSION=1 command nvim -S "$rc_file" '+let $AW_AUTO_SESSION=1'
    else
      AW_AUTO_SESSION=1 command nvim '+let $AW_AUTO_SESSION=1'
    fi
  fi
}

_fzf_color() {
  [[ "$VIMRC_BACKGROUND" == light ]] && print -r -- light || print -r -- dark
}

fzf-list-process() {
  local color kill_cmd list_cmd
  color="$(_fzf_color)"
  kill_cmd='pid=$(echo {} | grep -oE "^[0-9]+" | head -1); kill $pid 2>/dev/null'
  list_cmd='ps -eo pid,comm,start'
  ps -eo pid,comm,lstart \
    | fzf --reverse --no-mouse --color="$color" \
      --header 'Press <C-q> to kill the process, <C-r> to refresh the list.' \
      --bind 'ctrl-d:page-down' \
      --bind 'ctrl-u:page-up' \
      --bind "ctrl-q:execute-silent($kill_cmd)+kill-line+clear-query+reload($list_cmd)" \
      --bind "ctrl-r:reload($list_cmd)"
}

list-prs() {
  local reviewer="${1:-@me}"
  local review=0 color command message selection pr
  [[ "$2" == -Review ]] && review=1
  color="$(_fzf_color)"
  command="gh pr list --search \"is:open is:pr review-requested:${reviewer}\""
  message='Press <C-r> to refresh the list'
  (( review )) && message+=', <enter> to review the PR locally.'
  selection="$(eval "$command" \
    | fzf --reverse --no-mouse --color="$color" \
        --header "$message" \
        --bind 'ctrl-d:page-down' \
        --bind 'ctrl-u:page-up' \
        --bind "ctrl-r:reload($command)")"
  if (( review )) && [[ -n "$selection" ]]; then
    pr="$(echo "$selection" | grep -oE '^[0-9]+' | head -1)"
    if [[ -n "$pr" ]]; then
      gh pr diff "$pr" >tmp.patch && git apply tmp.patch
      if [[ $? -eq 0 ]]; then
        git add .
      fi
      rm -f tmp.patch
    fi
  fi
}

fzf-history() {
  local histfile="${HISTFILE:-$HOME/.zsh_history}"
  local selected all=0
  [[ "$1" == -All ]] && all=1
  if (( all )); then
    selected="$(tail -1000 "$histfile" | fzf --header \
      "Press Enter to copy the line, <C-r> to list all history, <C-l> to only list the last 1000." \
      --reverse --tac \
      --bind "ctrl-r:reload(cat $histfile)" \
      --bind "ctrl-l:reload(tail -1000 $histfile)")"
  else
    selected="$(cat "$histfile" | fzf --header \
      "Press Enter to copy the line, <C-r> to list all history, <C-l> to only list the last 1000." \
      --reverse --tac \
      --bind "ctrl-r:reload(cat $histfile)" \
      --bind "ctrl-l:reload(tail -1000 $histfile)")"
  fi
  [[ -n "$selected" ]] && {
    print -P "%F{blue}${selected}%f"
    print -rn -- "$selected" | pbcopy 2>/dev/null || true
  }
}

alias hs='fzf-history'
alias ps='fzf-list-process'

copy-pwd() {
  pwd | pbcopy
}

encode-base64() {
  print -r -- "$1" | base64
}

decode-base64() {
  print -r -- "$1" | base64 --decode | xxd -p -c 256
}

generate-tags() {
  local language="${1:-c++}"
  case "$language" in
    c++)
      ctags --exclude 'build*' --exclude 'install*' -R --fields=+l --languages=c++ .
      ;;
    python)
      ctags --exclude 'build/*' -R --fields=+l --languages=python --python-kinds=-iv .
      ;;
    c)
      ctags --exclude 'build*' --exclude 'install*' -R --fields=+l --languages=c++,c --python-kinds=-iv .
      ;;
    *)
      echo "$language is not supported." >&2
      return 1
      ;;
  esac
}

_set-alacritty-color() {
  local color="$1"
  local config_file="$HOME/.dotfiles/terminals/alacritty.yml"
  local content
  [[ -f "$config_file" ]] || return
  content="$(<"$config_file")"
  if [[ "$content" == *alacritty_catppuccin_dark.toml* && "$color" == light ]]; then
    content="${content//alacritty_catppuccin_dark.toml/alacritty_catppuccin_light.toml}"
  elif [[ "$content" == *alacritty_catppuccin_light.toml* && "$color" == dark ]]; then
    content="${content//alacritty_catppuccin_light.toml/alacritty_catppuccin_dark.toml}"
  else
    return
  fi
  print -r -- "$content" >"$config_file"
}

set-terminal-theme() {
  local color=""
  local change_all=1 env_only=0 match_theme=0 arg
  while (( $# > 0 )); do
    arg="$1"
    case "$arg" in
      light|dark) color="$arg"; shift ;;
      -MatchTheme) match_theme=1; shift ;;
      -EnvOnly) env_only=1; shift ;;
      -ChangeInAllNeovimInstances)
        shift
        [[ "$1" == "false" || "$1" == "0" ]] && change_all=0
        shift
        ;;
      *) shift ;;
    esac
  done

  if (( match_theme )); then
    if typeset -f is-dark-mode >/dev/null; then
      if is-dark-mode; then
        color=dark
      else
        color=light
      fi
    else
      echo "Is-Dark-Mode script does not exist. Please see github/furkanzmc/dotfiles for the function." >&2
      return 1
    fi
  fi

  if (( change_all && ! env_only )) && [[ -n "$color" ]]; then
    python3 "$HOME/.dotfiles/scripts/nvim.py" --command "\"set background=$color\"" >/dev/null 2>&1 &
  fi

  if [[ -n "$color" ]]; then
    export VIMRC_BACKGROUND="$color"
    export VIMRC_TERMINAL_THEME="$color"
    export FZF_DEFAULT_OPTS="--bind='ctrl-l:toggle-preview' --color=$color"
    _set-alacritty-color "$color"
    if [[ "$color" == light ]]; then
      export BAT_THEME=OneHalfLight
    else
      export BAT_THEME=OneHalfDark
    fi

    if typeset -f zsh-set-autosuggest-highlight >/dev/null 2>&1; then
      zsh-set-autosuggest-highlight
    fi
  fi
}

build-neovim() {
  local source_path="$1"
  local install_path="$2"
  local do_install=0
  [[ "$3" == -Install ]] && do_install=1

  [[ -d "$source_path" ]] || {
    echo "$source_path does not exist." >&2
    return 1
  }

  (
    cd "$source_path" || exit 1
    echo "Using $source_path as source directory."
    if [[ -d build ]]; then
      echo "Deleting the contents of the build directory."
      rm -rf build/*
    else
      mkdir build
    fi
    if [[ -d .deps ]]; then
      echo "Deleting the contents of the .deps directory."
      rm -rf .deps/*
    else
      mkdir .deps
    fi

    cd .deps || exit 1
    cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DUSE_BUNDLED=1 ../cmake.deps/ || exit 1
    ninja -j12 || exit 1

    cd ../build || exit 1
    cmake -G Ninja -DCMAKE_BUILD_TYPE=Release -DUSE_BUNDLED=1 -DCMAKE_INSTALL_PREFIX="$install_path" ../ || exit 1
    ninja -j12 || exit 1
    if (( do_install )); then
      ninja install || exit 1
    fi
    echo "Build succeeded."
  )
}

install-lua-lang-server() {
  local target="$1"
  git clone https://github.com/sumneko/lua-language-server "$target" || return 1
  local repo_dir="$target/lua-language-server"
  (
    cd "$repo_dir" || exit 1
    git submodule update --init --recursive
    ( cd 3rd/luamake && compile/install.sh )
    ./3rd/luamake/luamake rebuild
  )
}

post-notification() {
  local title="$1" message="$2"
  osascript -e "display notification \"$message\" with title \"$title\""
}

zsh-check-health() {
  echo "Checking for required binaries..."
  local bin
  for bin in fd nvim wc fzf ffmpeg eza bat rmtrash; do
    if ! command -v "$bin" >/dev/null 2>&1; then
      echo "  - Cannot find $bin..."
    fi
  done
  if ! typeset -f source-env >/dev/null 2>&1; then
    echo "  - Cannot find source-env..."
  fi
}

_normalize_repo_relative_path() {
  local p="$1"
  [[ -z "${p//[[:space:]]/}" ]] && { print -r -- "$p"; return }
  p="${p//\\//}"
  p="${p#"${p%%[![:space:]]*}"}"
  p="${p%"${p##*[![:space:]]}"}"
  p="${p##./}"
  p="${p%/}"
  print -r -- "$p"
}

_get_cwd_scope_relative_to_repo_root() {
  local repo_root="$1"
  local repo_root_resolved cwd relative
  repo_root_resolved="$(cd "$repo_root" && pwd -P)" || return
  cwd="$(pwd -P)"
  [[ "$cwd" == "${repo_root_resolved}" ]] && return
  [[ "$cwd" == "${repo_root_resolved}/"* ]] || return
  relative="${cwd#${repo_root_resolved}/}"
  _normalize_repo_relative_path "$relative"
}

_get_git_submodule_paths() {
  local repo_root="$1"
  shift
  local -a scope_paths=("$@")
  local -a raw paths scoped scope_norms sub scope_norm
  local line part

  if [[ -n "$repo_root" ]]; then
    raw=("${(@f)$(git -C "$repo_root" config --file .gitmodules --get-regexp '^submodule\..*\.path$' 2>/dev/null)}")
  else
    raw=("${(@f)$(git config --file .gitmodules --get-regexp '^submodule\..*\.path$' 2>/dev/null)}")
  fi
  (( ${#raw[@]} == 0 )) && return

  paths=()
  for line in "${raw[@]}"; do
    part="${line#* }"
    paths+=("$(_normalize_repo_relative_path "$part")")
  done

  if (( ${#scope_paths[@]} == 0 )); then
    print -l -- "${paths[@]}" | sort -u
    return
  fi

  for sub in "${paths[@]}"; do
    for scope_norm in "${scope_paths[@]}"; do
      scope_norm="$(_normalize_repo_relative_path "$scope_norm")"
      if [[ "$sub" == "$scope_norm" || "$scope_norm" == ${sub}/* || "$sub" == ${scope_norm}/* ]]; then
        scoped+=("$sub")
        break
      fi
    done
  done
  print -l -- "${scoped[@]}" | sort -u
}

_get_submodule_diff_name_only() {
  local submodule_path="$1" left_ref="$2" right_ref="$3" repo_root="$4"
  local sub_dir left right names
  if [[ -n "$repo_root" ]]; then
    sub_dir="${repo_root}/${submodule_path}"
  else
    sub_dir="$submodule_path"
  fi
  [[ -d "$sub_dir" ]] || return

  if [[ -n "$repo_root" ]]; then
    left="$(git -C "$repo_root" rev-parse "${left_ref}:${submodule_path}" 2>/dev/null)" || return
    right="$(git -C "$repo_root" rev-parse "${right_ref}:${submodule_path}" 2>/dev/null)" || return
  else
    left="$(git rev-parse "${left_ref}:${submodule_path}" 2>/dev/null)" || return
    right="$(git rev-parse "${right_ref}:${submodule_path}" 2>/dev/null)" || return
  fi
  [[ "$left" == "$right" ]] && return

  names=("${(@f)$(git -C "$sub_dir" diff --name-only "$left" "$right" 2>/dev/null)}")
  local n
  for n in "${names[@]}"; do
    print -r -- "${submodule_path}/${n}"
  done
}

_get_submodule_working_diff_name_only() {
  local submodule_path="$1" branch="$2" repo_root="$3"
  local sub_dir branch_commit names n
  if [[ -n "$repo_root" ]]; then
    sub_dir="${repo_root}/${submodule_path}"
  else
    sub_dir="$submodule_path"
  fi
  [[ -d "$sub_dir" ]] || return

  if [[ -n "$repo_root" ]]; then
    branch_commit="$(git -C "$repo_root" rev-parse "${branch}:${submodule_path}" 2>/dev/null)" || return
  else
    branch_commit="$(git rev-parse "${branch}:${submodule_path}" 2>/dev/null)" || return
  fi

  names=("${(@f)$(git -C "$sub_dir" diff --name-only "$branch_commit" 2>/dev/null)}")
  for n in "${names[@]}"; do
    print -r -- "${submodule_path}/${n}"
  done
}

_get_diff_branches_submodule_files() {
  local branch="$1" target="$2" repo_root="$3"
  shift 3
  local -a scope_paths=("$@")

  local -a subs files sub
  subs=("${(@f)$(_get_git_submodule_paths "$repo_root" "${scope_paths[@]}")}")
  files=()
  for sub in "${subs[@]}"; do
    if [[ -n "$target" ]]; then
      while IFS= read -r f; do
        [[ -n "$f" ]] && files+=("$f")
      done < <(_get_submodule_diff_name_only "$sub" "$branch" "$target" "$repo_root")
    else
      while IFS= read -r f; do
        [[ -n "$f" ]] && files+=("$f")
      done < <(_get_submodule_working_diff_name_only "$sub" "$branch" "$repo_root")
    fi
  done
  print -l -- "${files[@]}" | sort -u
}

_git_diff_name_only_between_refs() {
  local repo_root="$1" left="$2" right="$3"
  shift 3
  local -a extra=("$@")
  local -a names n

  names=("${(@0)$(git -C "$repo_root" diff -z "$left" "$right" --name-only "${extra[@]}")}")
  for n in "${names[@]}"; do
    [[ -n "$n" && "$n" != *$'\n'* && "$n" != *$'\r'* ]] && print -r -- "$n"
  done | LC_ALL=C sort -u
}

_fugitive_encode_path() {
  local path="$1"
  command -v python3 >/dev/null 2>&1 || {
    print -r -- "$path"
    return
  }
  python3 -c '
import sys
path = sys.argv[1]
out = []
for char in path:
    code = ord(char)
    if char in "%#?" or code < 32 or code == 127:
        out.append("%%%02X" % code)
    else:
        out.append(char)
sys.stdout.write("".join(out))
' "$path"
}

# commit_ref = revision under review; base_ref = parent / base. Always fugitive (never worktree).
_diff_branches_buffer_for_path() {
  local repo_root="$1" git_dir="$2" commit_ref="$3" base_ref="$4" path="$5"
  local encoded ref="$commit_ref"

  [[ "$path" == *$'\n'* || "$path" == *$'\r'* ]] && return 1

  encoded="$(_fugitive_encode_path "$path")"
  if ! git -C "$repo_root" cat-file -e "${commit_ref}:${path}" 2>/dev/null; then
    if git -C "$repo_root" cat-file -e "${base_ref}:${path}" 2>/dev/null; then
      ref="$base_ref"
    fi
  fi
  print -r -- "fugitive://${git_dir}//${ref}/${encoded}"
}

_diff_branches_open_nvim() {
  local neovide="$1"
  local nvim_cmd="$2"
  shift 2
  local -a files=("$@")
  if (( neovide )); then
    command neovide --fork --no-tabs "${files[@]}" -- "$nvim_cmd"
  else
    command nvim "$nvim_cmd" -- "${files[@]}"
  fi
}

diff-branches() {
  local branch="$1"
  shift
  local target="" neovide=0 submodules=0
  local -a paths=()

  if [[ $# -gt 0 && "$1" != -* ]]; then
    target="$1"
    shift
  fi

  while (( $# > 0 )); do
    case "$1" in
      -Neovide) neovide=1; shift ;;
      -Submodules) submodules=1; shift ;;
      *) paths+=("$1"); shift ;;
    esac
  done

  local repo_root nvim_cmd="" arguments=""
  if [[ -f .nvimrc ]]; then
    arguments='+source .nvimrc | '
  else
    arguments='+'
  fi

  repo_root="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "diff-branches must be run inside a git repository." >&2
    return 1
  }

  if (( submodules )); then
    local super_root
    super_root="$(git rev-parse --show-superproject-working-tree 2>/dev/null)"
    [[ -n "$super_root" ]] && repo_root="$super_root"
  fi

  local -a explicit_scope parent_scope submodule_scope path_args submodule_files
  explicit_scope=()
  if (( ${#paths[@]} > 0 )); then
    local p
    for p in "${paths[@]}"; do
      explicit_scope+=("$(_normalize_repo_relative_path "$p")")
    done
  fi

  parent_scope=("${explicit_scope[@]}")
  submodule_scope=()
  if (( submodules )); then
    local cwd_scope
    cwd_scope="$(_get_cwd_scope_relative_to_repo_root "$repo_root")"
    [[ -n "$cwd_scope" ]] && parent_scope=("$cwd_scope")
    submodule_scope=("${explicit_scope[@]}")
  fi

  path_args=()
  if (( ${#parent_scope[@]} > 0 )); then
    path_args=(-- "${parent_scope[@]}")
  fi

  submodule_files=()
  if (( submodules )); then
    submodule_files=("${(@f)$(_get_diff_branches_submodule_files "$branch" "$target" "$repo_root" "${submodule_scope[@]}")}")
  fi

  local -a repo_files files branch_files
  local git_dir commit_ref base_ref
  typeset -A submodule_set

  if [[ -n "$target" ]]; then
    commit_ref="$(git -C "$repo_root" rev-parse --verify "$branch^{commit}")" || {
      echo "diff-branches: not a commit or ref: $branch" >&2
      return 1
    }
    base_ref="$(git -C "$repo_root" rev-parse --verify "$target^{commit}")" || {
      echo "diff-branches: not a commit or ref: $target" >&2
      return 1
    }
    # gdiffsplit(commit, base) => Gdiffsplit! base for the current buffer.
    arguments+="nmap <leader>d :lua require('vimrc').gdiffsplit('${commit_ref}', '${base_ref}')<CR> "
    arguments+="nmap <leader>ra :MkReviewAdd<CR> "
    arguments+="nmap <leader>rn :MkReviewNoteAdd<CR> "
    repo_files=("${(@f)$(_git_diff_name_only_between_refs "$repo_root" "$base_ref" "$commit_ref" "${path_args[@]}")}")
    files=("${repo_files[@]}" "${submodule_files[@]}")
    files=("${(@f)$(print -l -- "${files[@]}" | LC_ALL=C sort -u)}")
    git_dir="$(git -C "$repo_root" rev-parse --absolute-git-dir)"
    submodule_set=()
    local f
    for f in "${submodule_files[@]}"; do
      submodule_set[$f]=1
    done
    branch_files=()
    for f in "${files[@]}"; do
      if (( ${+submodule_set[$f]} )); then
        branch_files+=("$f")
      elif url="$(_diff_branches_buffer_for_path "$repo_root" "$git_dir" "$commit_ref" "$base_ref" "$f")"; then
        branch_files+=("$url")
      fi
    done
    nvim_cmd="$arguments"
    _diff_branches_open_nvim "$neovide" "$nvim_cmd" "${branch_files[@]}"
  else
    arguments+="nmap <leader>d :Gdiffsplit! $branch<CR>"
    files=("${(@f)$(git -C "$repo_root" diff "$branch" --name-only "${path_args[@]}")}")
    if (( submodules )); then
      files=("${files[@]}" "${submodule_files[@]}")
      files=("${(@)$(print -l -- "${files[@]}" | sort -u)}")
    fi
    nvim_cmd="$arguments"
    _diff_branches_open_nvim "$neovide" "$nvim_cmd" "${files[@]}"
  fi
}

diff-pr() {
  local first="$1"
  shift

  if git rev-parse --verify "${first}^{commit}" &>/dev/null; then
    if ! git rev-parse --verify "${first}^^{commit}" &>/dev/null; then
      echo "diff-pr: commit has no parent (root commit): $first" >&2
      return 1
    fi
    diff-branches "$first" "${first}^" "$@"
    return $?
  fi

  local pr="$first" tmp
  tmp="$(mktemp)"
  gh pr diff "$pr" >"$tmp" && git apply "$tmp" && git add .
  rm -f "$tmp"
}

convert-video-to-gif() {
  ffmpeg -i "$1" -vf "fps=10,scale=1080:-1:flags=lanczos,split[s0][s1];[s0]palettegen[p];[s1][p]paletteuse" -loop 0 "$2"
}

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh utils in ${SECONDS}s."
fi