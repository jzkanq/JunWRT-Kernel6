#!/bin/sh
launch() (
  set -eu
  umask 077
  mode=${1-install}
  case "$mode" in install|check|trial|resume) ;; *) exit 2;; esac
  f=$(mktemp /tmp/junwrt.XXXXXX)
  trap 'rm -f "$f"' EXIT
  curl -fsSL --proto '=https' --proto-redir '=https' https://github.com/jzkanq/JunWRT-Kernel6/releases/download/r34-rc2/i.sh -o "$f"
  echo "a49fe9b8e0b287fd3b4bae1f0077e8e8b1cd31a47b8d8a60f61e29f72257dc0c  $f" | sha256sum -c -
  sh "$f" "$mode"
)
launch "$@"
