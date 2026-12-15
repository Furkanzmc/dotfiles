#!/usr/bin/env zsh

autoload -Uz compinit

if [[ -d /opt/homebrew/share/zsh/site-functions ]]; then
  fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
elif [[ -d /usr/local/share/zsh/site-functions ]]; then
  fpath=(/usr/local/share/zsh/site-functions $fpath)
fi

compinit -C

# Pattern chars in path args (e.g. cd ~/.*file → ~/.dotfiles); glob_complete helps Tab.
setopt globdots glob_complete
zstyle ':completion:*' completer _complete _match _expand _correct _approximate _ignored

# Directory globs for cd/pushd: implicit trailing * (PowerShell-style) and only directories.
# Custom completers cannot compadd reliably here; menu-complete is handled in ZLE below.
_cdglob_directory_matches() {
  local word=$1

  [[ $word == *[\?\*]* ]] || return 1

  emulate -L zsh
  setopt localoptions extendedglob globdots nullglob

  local dir tail repl_prefix
  if [[ $word == "~/"* ]]; then
    repl_prefix="~/"
    local rest=${word#\~/}
    if [[ $rest == */* ]]; then
      dir=$HOME/${rest%/*}
      tail=${rest##*/}
    else
      dir=$HOME
      tail=$rest
    fi
  elif [[ $word == "~"* ]]; then
    return 1
  elif [[ $word == /* ]]; then
    repl_prefix=''
    if [[ $word == */* ]]; then
      dir=${word%/*}
      tail=${word##*/}
    else
      dir=/
      tail=$word
    fi
  else
    repl_prefix=''
    if [[ $word == */* ]]; then
      dir=${word%/*}
      [[ $dir != /* ]] && dir=$PWD/$dir
      tail=${word##*/}
    else
      dir=$PWD
      tail=$word
    fi
  fi

  [[ -d $dir && $tail == *[\?\*]* ]] || return 1

  local pattern=$tail
  [[ $pattern != *\* ]] && pattern="${pattern}*"

  local -a matches
  matches=( $dir/$~pattern(N-/N) )
  (( $#matches )) || return 1

  local -a cdglob_out
  if [[ $repl_prefix == "~/" ]]; then
    local m
    for m in $matches; do cdglob_out+=( '~/'${${m%/}#$HOME/} ); done
  else
    cdglob_out=( $matches )
  fi
  REPLY=("${cdglob_out[@]}")
  return 0
}

typeset -g _CDGLOB_MENU_WORD=''
typeset -ga _CDGLOB_MENU_ITEMS=()
typeset -g _CDGLOB_MENU_IDX=0

_cdglob_menu_cycle() {
  local step=$1
  emulate -L zsh

  local -a lbwords
  lbwords=(${=LBUFFER})
  (( $#lbwords >= 2 )) || return 1
  local cmd=$lbwords[1]
  [[ $cmd == (cd|chdir|pushd) ]] || return 1

  local word=${(j: :)lbwords[2,-1]}

  local -a matches
  _cdglob_directory_matches "$word" || return 1
  matches=( "$REPLY[@]" )

  if [[ $LASTWIDGET != (zsh-menu-complete|zsh-reverse-menu-complete) || $_CDGLOB_MENU_WORD != "$word" ]]; then
    _CDGLOB_MENU_WORD=$word
    _CDGLOB_MENU_ITEMS=($matches)
    _CDGLOB_MENU_IDX=0
  else
    _CDGLOB_MENU_IDX=$(( (_CDGLOB_MENU_IDX + step + $#_CDGLOB_MENU_ITEMS) % $#_CDGLOB_MENU_ITEMS ))
  fi

  local choice=${_CDGLOB_MENU_ITEMS[$((_CDGLOB_MENU_IDX + 1))]}
  local prefix=${LBUFFER%$word}
  LBUFFER=$prefix$choice
  CURSOR=$#LBUFFER
  zle redisplay
  return 0
}

zsh-menu-complete() {
  _cdglob_menu_cycle 1 || zle menu-complete
}

zsh-reverse-menu-complete() {
  _cdglob_menu_cycle -1 || zle reverse-menu-complete
}

zle -N zsh-menu-complete
zle -N zsh-reverse-menu-complete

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