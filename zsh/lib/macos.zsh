#!/usr/bin/env zsh

export EDITOR='nvim'
export ICLOUD="$HOME/Library/Mobile Documents/com~apple~CloudDocs/"

is-dark-mode() {
  local output
  output="$(~/.dotfiles/scripts/Is-Dark-Theme.osascript | tr -d '[:space:]')"
  if [[ "$output" == "false" ]]; then
    return 1
  elif [[ "$output" == "true" ]]; then
    return 0
  else
    echo "Cannot parse output: $output" >&2
    return 2
  fi
}

toggle-dark-mode() {
  ~/.dotfiles/scripts/Toggle-Dark-Mode.osascript >/dev/null
}

enable-dylib-verbose() {
  export DYLD_PRINT_LIBRARIES=1
  export DYLD_PRINT_LIBRARIES_POST_LAUNCH=1
  export DYLD_PRINT_RPATHS=1
}

disable-dylib-verbose() {
  export DYLD_PRINT_LIBRARIES=0
  export DYLD_PRINT_LIBRARIES_POST_LAUNCH=0
  export DYLD_PRINT_RPATHS=0
}

lock-file() { chflags uchg "$1"; }
unlock-file() { chflags nouchg "$1"; }

is-file-locked() {
  local output
  output="$(/usr/bin/find "$1" -flags uchg 2>/dev/null)"
  [[ -n "$output" ]]
}

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh macOS in ${SECONDS}s."
fi