#!/bin/sh
launch() (
  set -eu
  umask 077
  mode=${1-install}
  case "$mode" in install|check|trial|resume) ;; *) exit 2;; esac
  f=$(mktemp /tmp/junwrt.XXXXXX)
  trap 'rm -f "$f"' EXIT
  curl -fsSL --proto '=https' --proto-redir '=https' https://github.com/jzkanq/JunWRT-Kernel6/releases/download/r35-final/i-stock.sh -o "$f"
  echo "7c4f7d25ef67657e6001ca52707194344db98d05379e9972898e954d4c714cc4  $f" | sha256sum -c -
  sh "$f" "$mode"
)
launch "$@"
