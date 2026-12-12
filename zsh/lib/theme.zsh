#!/usr/bin/env zsh

# Sync terminal + Vim env from ~/.dotfiles/zsh/tmp_dirs/system_theme (pwsh path as fallback).

typeset -ga ZSH_SYSTEM_THEME_DIRS=(
  "${ZSH_DOTFILES:-$HOME/.dotfiles/zsh}/tmp_dirs"
  "${HOME}/.dotfiles/pwsh/tmp_dirs"
)

_zsh_find_system_theme_file() {
  local d
  for d in "${ZSH_SYSTEM_THEME_DIRS[@]}"; do
    if [[ -f "$d/system_theme" ]]; then
      print -r -- "$d/system_theme"
      return 0
    fi
  done
  return 1
}

_zsh_normalize_theme_name() {
  local value="${1//[[:space:]]/}"
  case "$value" in
    light | dark) print -r -- "$value" ;;
    *) return 1 ;;
  esac
}

# Sets VIMRC_BACKGROUND, VIMRC_TERMINAL_THEME, FZF_DEFAULT_OPTS, BAT_THEME, etc.
zsh-apply-system-theme() {
  typeset -f set-terminal-theme >/dev/null 2>&1 || return 0

  local theme_file dir current_theme_file content current_content theme
  theme_file="$(_zsh_find_system_theme_file)" || return 0
  dir="${theme_file:h}"
  current_theme_file="$dir/system_theme_current"

  content="$(<"$theme_file")"
  theme="$(_zsh_normalize_theme_name "$content")" || return 0

  current_content=""
  if [[ -f "$current_theme_file" ]]; then
    current_content="$(<"$current_theme_file")"
    current_content="${current_content//[[:space:]]/}"
  fi

  if [[ "$theme" != "$current_content" ]]; then
    set-terminal-theme "$theme" -EnvOnly
    print -r -- "$theme" >"$current_theme_file"
  else
    set-terminal-theme "$theme" -EnvOnly
  fi
}

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh theme sync in ${SECONDS}s."
fi