#!/usr/bin/env zsh

autoload -Uz compinit

if [[ -d /opt/homebrew/share/zsh/site-functions ]]; then
  fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
elif [[ -d /usr/local/share/zsh/site-functions ]]; then
  fpath=(/usr/local/share/zsh/site-functions $fpath)
fi

compinit -C

# Case-insensitive completion (paths, files, and other matchers).
zstyle ':completion:*' matcher-list \
  'm:{a-zA-Z}={A-Za-z}' \
  'r:|=*| l:|=* r:|=*'

# Git: use Homebrew _git + git-completion.bash (do not set script=true; that sources /usr/bin/true).

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh completion in ${SECONDS}s."
fi