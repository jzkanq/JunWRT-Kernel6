#!/bin/sh
launch() (
  set -eu
  umask 077
  mode=${1-install}
  case "$mode" in install|check|trial|resume) ;; *) exit 2;; esac
  f=$(mktemp /tmp/junwrt.XXXXXX)
  trap 'rm -f "$f"' EXIT
  curl -fsSL --proto '=https' --proto-redir '=https' https://github.com/jzkanq/JunWRT-Kernel6/releases/download/r35-rc2/i.sh -o "$f"
  echo "e8b131d96d7de6eb62ee4411c618fe106d336211d10654f696c32c323e9a6310  $f" | sha256sum -c -
  sh "$f" "$mode"
)
launch "$@"
