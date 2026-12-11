#!/usr/bin/env bash
set -euo pipefail

DOTFILES_ROOT="${DOTFILES_ROOT:-${HOME}/.dotfiles}"
ZSH_DIR="${DOTFILES_ROOT}/zsh"
VENDOR_DIR="${ZSH_DIR}/vendor"
MANIFEST="${ZSH_DIR}/plugins.manifest"

if [[ ! -f "$MANIFEST" ]]; then
  echo "Missing ${MANIFEST}" >&2
  exit 1
fi

_brew_share_path() {
  local name="$1"
  local prefix=""
  if command -v brew &>/dev/null; then
    prefix="$(brew --prefix "$name" 2>/dev/null || true)"
  fi
  if [[ -z "$prefix" ]]; then
    if [[ -d /opt/homebrew/opt/${name} ]]; then
      prefix="/opt/homebrew/opt/${name}"
    elif [[ -d /usr/local/opt/${name} ]]; then
      prefix="/usr/local/opt/${name}"
    fi
  fi
  if [[ -n "$prefix" && -f "${prefix}/share/${name}/${name}.zsh" ]]; then
    echo "${prefix}/share/${name}/${name}.zsh"
    return 0
  fi
  if [[ -f "/opt/homebrew/share/${name}/${name}.zsh" ]]; then
    echo "/opt/homebrew/share/${name}/${name}.zsh"
    return 0
  fi
  if [[ -f "/usr/local/share/${name}/${name}.zsh" ]]; then
    echo "/usr/local/share/${name}/${name}.zsh"
    return 0
  fi
  return 1
}

_vendor_plugin_path() {
  local vendor_name="$1"
  local path="${VENDOR_DIR}/${vendor_name}/${vendor_name}.zsh"
  if [[ -f "$path" ]]; then
    echo "$path"
    return 0
  fi
  return 1
}

plugin_installed() {
  local vendor_name="$1"
  local brew_formula="$2"
  _brew_share_path "$brew_formula" &>/dev/null || _vendor_plugin_path "$vendor_name" &>/dev/null
}

install_plugin_line() {
  local line="$1"
  [[ -z "$line" || "$line" == \#* ]] && return 0

  local vendor_name brew_formula git_url
  IFS='|' read -r vendor_name brew_formula git_url <<<"$line"

  if plugin_installed "$vendor_name" "$brew_formula"; then
    echo "zsh plugin ${vendor_name}: already installed"
    return 0
  fi

  if command -v brew &>/dev/null; then
    echo "zsh plugin ${vendor_name}: installing via Homebrew (${brew_formula})..."
    if brew install "$brew_formula"; then
      if plugin_installed "$vendor_name" "$brew_formula"; then
        return 0
      fi
    fi
    echo "zsh plugin ${vendor_name}: Homebrew install did not produce expected files; trying git..." >&2
  fi

  if [[ -z "$git_url" ]]; then
    echo "zsh plugin ${vendor_name}: no git URL and brew install failed" >&2
    return 1
  fi

  mkdir -p "$VENDOR_DIR"
  local dest="${VENDOR_DIR}/${vendor_name}"
  if [[ -d "$dest/.git" ]]; then
    echo "zsh plugin ${vendor_name}: updating git checkout..."
    git -C "$dest" pull --ff-only
  else
    echo "zsh plugin ${vendor_name}: cloning to ${dest}..."
    git clone --depth 1 "$git_url" "$dest"
  fi

  if ! plugin_installed "$vendor_name" "$brew_formula"; then
    echo "zsh plugin ${vendor_name}: install failed" >&2
    return 1
  fi

  echo "zsh plugin ${vendor_name}: installed"
}

main() {
  local line
  while IFS= read -r line || [[ -n "$line" ]]; do
    install_plugin_line "$line"
  done <"$MANIFEST"
}

main "$@"