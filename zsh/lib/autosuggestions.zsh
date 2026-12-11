#!/usr/bin/env zsh

# zsh-users/zsh-autosuggestions (brew install zsh-autosuggestions)

# Colors match pwsh PSReadLine InlinePrediction (see Pwsh-Utils Set-Terminal-Theme).
zsh-set-autosuggest-highlight() {
  if [[ "${VIMRC_BACKGROUND:-dark}" == light ]]; then
    typeset -g ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#e2aab0'
  else
    typeset -g ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#725658'
  fi
}

zsh-set-autosuggest-highlight

typeset -g ZSH_AUTOSUGGEST_STRATEGY=(history)

# Plugin partial accept: one word forward per Tab (vi-forward-word in insert mode).
typeset -ga ZSH_AUTOSUGGEST_PARTIAL_ACCEPT_WIDGETS=(
  forward-word
  emacs-forward-word
  vi-forward-word
  vi-forward-word-end
  vi-forward-blank-word
  vi-forward-blank-word-end
  vi-find-next-char
  vi-find-next-char-skip
)

if [[ -z "${HOMEBREW_PREFIX:-}" ]]; then
  if [[ -d /opt/homebrew ]]; then
    typeset -g HOMEBREW_PREFIX=/opt/homebrew
  elif [[ -d /usr/local ]]; then
    typeset -g HOMEBREW_PREFIX=/usr/local
  fi
fi

_zsh_autosuggest_installed() {
  local -a paths=(
    "${HOMEBREW_PREFIX}/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
    "/opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
    "/usr/local/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
    "${ZSH_DOTFILES:-$HOME/.dotfiles/zsh}/vendor/zsh-autosuggestions/zsh-autosuggestions.zsh"
  )
  local p
  for p in "${paths[@]}"; do
    [[ -f "$p" ]] && return 0
  done
  return 1
}

if ! _zsh_autosuggest_installed && [[ -z "${ZSH_SKIP_PLUGIN_INSTALL:-}" ]]; then
  local _installer="${ZSH_DOTFILES:-$HOME/.dotfiles/zsh}/install-plugins.sh"
  if [[ -x "$_installer" ]]; then
    "$_installer" >/dev/null 2>&1 || true
  fi
  unset _installer
fi

local -a _autosuggest_sources=(
  "${HOMEBREW_PREFIX}/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
  "/opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
  "/usr/local/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
  "${ZSH_DOTFILES:-$HOME/.dotfiles/zsh}/vendor/zsh-autosuggestions/zsh-autosuggestions.zsh"
)

local _src _loaded=0
for _src in "${_autosuggest_sources[@]}"; do
  if [[ -f "$_src" ]]; then
    source "$_src"
    _loaded=1
    break
  fi
done
unset _src _autosuggest_sources

if (( !_loaded )) || ! zle -l autosuggest-accept &>/dev/null; then
  echo "[dotfiles] zsh-autosuggestions not found (brew install zsh-autosuggestions)." >&2
  return 0
fi

zle-line-init() {
  zle zsh-vi-line-init
}

zle-keymap-select() {
  zle zsh-vi-update-keymap
}

zle -N zle-line-init
zle -N zle-keymap-select

_bind_autosuggest_accept() {
  bindkey -M viins "$1" autosuggest-accept
  bindkey -M emacs "$1" autosuggest-accept
}

_bind_tab_partial_word() {
  bindkey -M viins "$1" vi-forward-word
  bindkey -M emacs "$1" forward-word
}

_bind_tab_partial_word '^I'
_bind_autosuggest_accept '^[[Z'
_bind_autosuggest_accept '^[[1;2Z'
_bind_autosuggest_accept '^[[1;2;Z'

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh autosuggestions in ${SECONDS}s."
fi