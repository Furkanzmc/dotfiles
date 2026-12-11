#!/usr/bin/env zsh

if [[ -n "$NVIM_LISTEN_ADDRESS" ]] && command -v nvr >/dev/null 2>&1; then
  nvim-open-remote() {
  local mode="$1"
  shift
    case "$mode" in
      Vertical) nvr -O "$@" ;;
      Horizontal) nvr -o "$@" ;;
      Tab) nvr --remote-tab "$@" ;;
      Current) nvr -l "$@" ;;
      *) return 1 ;;
    esac
  }

  nvim-open-current() {
    nvim-open-remote Current "$@"
  }

  nvim-run-command() {
    local command="$1"
    local mode="${2:-Current}"
    if [[ "$mode" == Current ]]; then
      nvr -cc "$command" --servername "$NVIM_LISTEN_ADDRESS" -s
    elif [[ "$mode" == All ]]; then
      python3 "$HOME/.dotfiles/scripts/nvim.py" --command "$command"
    fi
  }

  alias nvim='nvim-open-current'
  alias nvc='nvim-run-command'
fi

if [[ -n "$ZSH_TIME" ]]; then
  echo "Loaded zsh vim in ${SECONDS}s."
fi