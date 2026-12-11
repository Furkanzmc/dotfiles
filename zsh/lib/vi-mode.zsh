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

# ^W kills back to whitespace or / (path segment), not the whole spaced argument.
backward-kill-token() {
  local pos=$CURSOR
  local ch
  while (( pos > 0 )); do
    ch="${BUFFER:$((pos - 1)):1}"
    if [[ "$ch" == ' ' || "$ch" == $'\t' || "$ch" == '/' ]]; then
      break
    fi
    (( pos-- ))
  done
  BUFFER="${BUFFER[1,${pos}]}${BUFFER[$((CURSOR + 1)),-1]}"
  CURSOR=$pos
  zle redisplay
}

zle -N backward-kill-token

# Insert mode bindings (pwsh profile parity where applicable).
bindkey -M viins '^N' menu-complete
bindkey -M viins '^P' reverse-menu-complete
bindkey -M viins '^W' backward-kill-token
bindkey -M emacs '^W' backward-kill-token
bindkey -M viins '^J' accept-line
bindkey -M viins '^H' backward-delete-char
bindkey -M viins '^?' backward-delete-char

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh vi mode in ${SECONDS}s."
fi