#!/usr/bin/env zsh

autoload -Uz compinit

if [[ -d /opt/homebrew/share/zsh/site-functions ]]; then
  fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
elif [[ -d /usr/local/share/zsh/site-functions ]]; then
  fpath=(/usr/local/share/zsh/site-functions $fpath)
fi

compinit -C

# Case-insensitive matching everywhere. Do not add `l:|=* r:|=*` to the global
# matcher-list: it breaks _path_files when completing partial paths (e.g.
# `cd ~/Development/fa` + menu-complete) with compadd "unknown match specification
# character `|'".
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

# Directory-changing builtins complete filesystem paths via _path_files.
zstyle ':completion:*:cd:*' matcher-list \
  'm:{a-zA-Z}={A-Za-z}' 'r:|/=* r:|=*'
zstyle ':completion:*:pushd:*' matcher-list \
  'm:{a-zA-Z}={A-Za-z}' 'r:|/=* r:|=*'

# Git: use Homebrew _git + git-completion.bash (do not set script=true; that sources /usr/bin/true).

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh completion in ${SECONDS}s."
fi