#!/usr/bin/env zsh

autoload -Uz colors
colors

_zsh_git_status_dict() {
  local -a status
  local branch_line staged modified new deleted behind ahead
  status=("${(@f)$(git status --short --branch 2>/dev/null)}") || return 1
  branch_line="${status[1]}"
  staged="$(print -l -- "${status[@]}" | grep -cE '^(R|M|D)' || true)"
  modified="$(print -l -- "${status[@]}" | grep -cE '^(MM| M)' || true)"
  new="$(print -l -- "${status[@]}" | grep -cE '^(\?\?| \?\?)' || true)"
  deleted="$(print -l -- "${status[@]}" | grep -cE '^(DD| D)' || true)"
  behind=0 ahead=0
  [[ "$branch_line" =~ 'behind ([0-9]+)' ]] && behind="${match[1]}"
  [[ "$branch_line" =~ 'ahead ([0-9]+)' ]] && ahead="${match[1]}"
  print -r -- "$modified $deleted $new $staged $ahead $behind"
}

cache-git-status() {
  local git_dir lock_file status_file
  local modified deleted new staged ahead behind

  git_dir="$(git rev-parse --git-dir 2>/dev/null)" || return
  lock_file="${git_dir}/index.lock"
  status_file="${git_dir}/status_prompt.json"
  [[ -f "$lock_file" ]] && return

  read -r modified deleted new staged ahead behind < <(_zsh_git_status_dict) || return
  print -r -- "{\"modified\":$modified,\"deleted\":$deleted,\"untracked\":$new,\"staged\":$staged,\"ahead\":$ahead,\"behind\":$behind}" >"$status_file"
}

source-local-profile() {
  local profile="" tick
  if [[ -f "$PWD/.zprofile" ]]; then
    profile="$PWD/.zprofile"
  elif [[ -f "$PWD/.profile.zsh" ]]; then
    profile="$PWD/.profile.zsh"
  else
    return
  fi
  tick="$(stat -f '%m' "$profile" 2>/dev/null || stat -c '%Y' "$profile" 2>/dev/null)"
  if [[ "$tick" != "${_ZSH_LOCAL_PROFILE_MTIME:-}" ]]; then
    source "$profile"
    _ZSH_LOCAL_PROFILE_MTIME="$tick"
  fi
}

_zsh_theme_from_system_files() {
  local theme_file="$HOME/.dotfiles/pwsh/tmp_dirs/system_theme"
  local current_theme_file="$HOME/.dotfiles/pwsh/tmp_dirs/system_theme_current"
  local content current_content
  [[ -f "$theme_file" ]] || return
  content="$(<"$theme_file")"
  if [[ -f "$current_theme_file" ]]; then
    current_content="$(<"$current_theme_file")"
    if [[ "$content" != "$current_content" ]]; then
      set-terminal-theme "$content" -EnvOnly
      print -r -- "$content" >"$current_theme_file"
    else
      set-terminal-theme "$content" -EnvOnly
    fi
  else
    set-terminal-theme "$content" -EnvOnly
    print -r -- "$content" >"$current_theme_file"
  fi
}

_zsh_write_git_prompt() {
  local git_dir branch_file branch_name rebase_merge
  local status_file staged modified deleted untracked behind ahead
  local -A data

  git_dir="$(git rev-parse --git-dir 2>/dev/null)" || {
    print -rn -- ' '
    return
  }

  branch_file="${git_dir}/HEAD"
  branch_name="$(<"$branch_file")"
  branch_name="${branch_name#ref: }"
  branch_name="${branch_name#refs/heads/}"

  rebase_merge="${git_dir}/rebase-merge"
  if [[ -d "$rebase_merge" ]]; then
    printf '%s' " $fg[cyan] ${branch_name}$reset_color"
    printf '%s' "$fg[green]:$reset_color"
    if [[ -f "${rebase_merge}/interactive" ]]; then
      printf '%s' "$fg[blue]REBASE-I$reset_color"
    else
      printf '%s' "$fg[blue]REBASE-M$reset_color"
    fi
  else
    printf '%s' " $fg[cyan] ${branch_name}$reset_color"
  fi

  [[ -n "$ZSH_GIT_PROMPT_DISABLED" ]] && {
    print -rn -- ' '
    return
  }

  if [[ -z "$ZSH_PROMPT_CACHE_PID" ]] || ! kill -0 "$ZSH_PROMPT_CACHE_PID" 2>/dev/null; then
    ( cache-git-status ) >"$HOME/.dotfiles/zsh/tmp_dirs/out_null" \
      2>"$HOME/.dotfiles/zsh/tmp_dirs/out_null_err" &
    ZSH_PROMPT_CACHE_PID=$!
  fi

  status_file="${git_dir}/status_prompt.json"
  if [[ ! -f "$status_file" ]]; then
    printf '%s' "$fg[cyan]($fg[yellow]…$fg[cyan]) $reset_color"
    return
  fi

  if ! command -v python3 >/dev/null 2>&1; then
    print -rn -- ' '
    return
  fi

  read -r staged modified deleted untracked behind ahead < <(
    python3 -c "import json; d=json.load(open('$status_file')); print(d.get('staged',0), d.get('modified',0), d.get('deleted',0), d.get('untracked',0), d.get('behind',0), d.get('ahead',0))"
  )

  if (( staged == 0 && modified == 0 && deleted == 0 && untracked == 0 && behind == 0 && ahead == 0 )); then
    printf '%s' "$fg[green] ✔  $reset_color"
    return
  fi

  printf '%s' "$fg[cyan]($reset_color"
  (( staged > 0 )) && printf '%s' "$fg[blue]●${staged}$reset_color"
  (( modified > 0 )) && printf '%s' "$fg[blue]+${modified}$reset_color"
  (( deleted > 0 )) && printf '%s' "$fg[red]-${deleted}$reset_color"
  (( untracked > 0 )) && printf '%s' "$fg[yellow]?${untracked}$reset_color"
  (( behind > 0 )) && printf '%s' "$fg[red]↓${behind}$reset_color"
  (( ahead > 0 )) && printf '%s' "$fg[green]↑${ahead}$reset_color"
  printf '%s' "$fg[cyan]) $reset_color"
}

precmd_prompt() {
  local exit_code=$? last_ok=1 loc arrow_color prompt_arrows
  source-local-profile
  _zsh_theme_from_system_files
  (( exit_code != 0 )) && last_ok=0

  PS1=""
  if [[ -n "$VIRTUAL_ENV" ]]; then
    PS1+="%F{yellow}(.venv"
    [[ -n "$ENV_NAME" ]] && PS1+="%F{green}:${ENV_NAME}"
    PS1+="%F{yellow}) %f"
  elif [[ -n "$ENV_NAME" ]]; then
    PS1+="%F{green}(${ENV_NAME}) %f"
  fi

  loc="${PWD/#$HOME/~}"
  PS1+="%F{blue}${loc}%f"
  PS1+="$(_zsh_write_git_prompt)"
  PS1+="%F{yellow}[$(date +%H:%M:%S)]%f"

  if (( last_ok )); then
    arrow_color="%F{green}"
  else
    PS1+="%F{red} ! ${exit_code}%f"
    arrow_color="%F{red}"
  fi
  PS1+=$'\n'"${arrow_color}=>%f "
}

precmd_functions+=(precmd_prompt)

touch "$HOME/.dotfiles/zsh/tmp_dirs/out_null" "$HOME/.dotfiles/zsh/tmp_dirs/out_null_err" 2>/dev/null

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh prompt in ${SECONDS}s."
fi