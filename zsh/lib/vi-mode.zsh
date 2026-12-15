#!/usr/bin/env zsh

# Vi line editor (matches PSReadLine EditMode Vi + ViModeIndicator cursor).
bindkey -v
export KEYTIMEOUT=1

_zsh_vi_cursor() {
  case $KEYMAP in
    vicmd | viopp) print -rn -- $'\e[1 q' ;; # steady block
    *) print -rn -- $'\e[5 q' ;;              # steady bar (insert)
  esac
}

zsh-vi-update-keymap() {
  _zsh_vi_cursor
}

zsh-vi-line-init() {
  _zsh_vi_cursor
}

zle -N zsh-vi-update-keymap
zle -N zsh-vi-line-init

# ^W word boundaries: zsh contrib select-word-style (ships with zsh; no extra install).
if [[ -d /opt/homebrew/share/zsh/functions ]]; then
  fpath=(/opt/homebrew/share/zsh/functions $fpath)
elif [[ -d /usr/share/zsh/functions ]]; then
  fpath=(/usr/share/zsh/functions $fpath)
fi

autoload -Uz select-word-style
# bash: alnum-only words (/ and | are boundaries); skip whitespace before kill.
select-word-style bash

# Insert mode bindings (pwsh profile parity where applicable).
bindkey -M viins '^N' zsh-menu-complete
bindkey -M viins '^P' zsh-reverse-menu-complete
bindkey -M viins '^W' backward-kill-word
bindkey -M emacs '^W' backward-kill-word
bindkey -M viins '^J' accept-line
bindkey -M viins '^H' backward-delete-char
bindkey -M viins '^?' backward-delete-char

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh vi mode in ${SECONDS}s."
fi