#!/usr/bin/env zsh

vit() { command nvim "+Git"; }
vnote() { command nvim "+ZkBrowse"; }

alias :e='nvim'
alias :q='exit'
alias find='fd'
alias vim='nvim'
alias ls='eza'

export MANPAGER='nvim -U NORC +Man!'

if [[ "$OSTYPE" == darwin* ]]; then
  alias trash='rmtrash'
  alias cat='bat'
fi

# shellcheck disable=SC1003
alias ':'='source-env'

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh alias in ${SECONDS}s."
fi