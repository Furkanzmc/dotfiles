#!/usr/bin/env zsh

export VIRTUAL_ENV_DISABLE_PROMPT=1
if [[ -n "$VIRTUAL_ENV" && -f "${VIRTUAL_ENV}/bin/activate" ]]; then
  source "${VIRTUAL_ENV}/bin/activate"
fi

typeset -g ZSH_DOTFILES="${ZSH_DOTFILES:-$HOME/.dotfiles/zsh}"
typeset -g ZSH_LIB="${ZSH_DOTFILES}/lib"

if [[ -n "$ZSH_TIME" ]]; then
  typeset -g ZSH_MAIN_START=$SECONDS
  typeset -g ZSH_SECTION_START=$SECONDS
fi

source "$ZSH_LIB/dotenv.zsh"
source "$ZSH_LIB/vim.zsh"
source "$ZSH_LIB/completion.zsh"

if [[ "$OSTYPE" == darwin* ]]; then
  source "$ZSH_LIB/macos.zsh"
fi

source "$ZSH_LIB/utils.zsh"
source "$ZSH_LIB/theme.zsh"
source "$ZSH_LIB/ffmpeg.zsh"
source "$ZSH_LIB/alias.zsh"
source "$ZSH_LIB/prompt.zsh"

zsh-apply-system-theme
source "$ZSH_LIB/vi-mode.zsh"
source "$ZSH_LIB/autosuggestions.zsh"

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh config in $(( SECONDS - ZSH_MAIN_START )) seconds."
fi