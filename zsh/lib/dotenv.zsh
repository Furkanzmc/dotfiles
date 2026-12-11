#!/usr/bin/env zsh

_get_env_var_parts() {
  local line="$1"
  if [[ "$line" != *"="* ]]; then
    return 1
  fi
  local var="${line%%=*}"
  var="${var#"${var%%[![:space:]]*}"}"
  var="${var%"${var##*[![:space:]]}"}"
  local value="${line#*=}"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  if [[ "${value:0:1}" == '"' && "${value: -1}" == '"' ]]; then
    value="${value:1:-1}"
  fi
  print -r -- "$var"
  print -r -- "$value"
}

dotenv() {
  local path="$1"
  local load="${2:-1}"
  local line parts var value

  [[ -f "$path" ]] || return 1

  while IFS= read -r line || [[ -n "$line" ]]; do
    if ! read -r var value < <(_get_env_var_parts "$line"); then
      continue
    fi
    [[ -n "$var" ]] || continue
    if (( load )); then
      export "$var=$value"
    else
      unset "$var"
    fi
  done <"$path"
}

source-env() {
  dotenv "$1" 1
}

deactivate-env() {
  dotenv "$1" 0
}