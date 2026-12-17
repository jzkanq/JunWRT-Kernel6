#!/bin/sh
launch() (
  set -eu
  umask 077
  mode=${1-install}
  case "$mode" in install|check|trial|resume) ;; *) exit 2;; esac
  f=$(mktemp /tmp/junwrt.XXXXXX)
  trap 'rm -f "$f"' EXIT
  curl -fsSL --proto '=https' --proto-redir '=https' https://github.com/jzkanq/JunWRT-Kernel6/releases/download/r35-final/i.sh -o "$f"
  echo "704261f6d0e0eaa849f27666bf5393a4e885bd6f977516b2c9ce1a4107c93999  $f" | sha256sum -c -
  sh "$f" "$mode"
)
launch "$@"
