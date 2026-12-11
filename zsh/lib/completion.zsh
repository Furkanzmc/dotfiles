#!/usr/bin/env zsh

autoload -Uz compinit
compinit -C

# Case-insensitive completion (paths, files, and other matchers).
zstyle ':completion:*' matcher-list \
  'm:{a-zA-Z}={A-Za-z}' \
  'r:|=*| l:|=* r:|=*'

if command -v git >/dev/null 2>&1; then
  zstyle ':completion:*:*:git:*' script true
fi

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh completion in ${SECONDS}s."
fi