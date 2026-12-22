#!/usr/bin/env bash
set -euo pipefail

dotdir=$(cd "$(dirname "$0")" && pwd)
mode=install

usage() {
  echo "Usage: $(basename "$0") [-c|--check|-f|--fix|--force]" >&2
  exit 1
}

if [ $# -gt 1 ]; then
  usage
elif [ $# -eq 1 ]; then
  case "$1" in
    -c|--check) mode=check ;;
    -f|--fix|--force|force) mode=fix ;;
    *) usage ;;
  esac
fi

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

link_file() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  ln -sfT "$src" "$dst"
}

status=0

while IFS=: read -r sfile dfile || [ -n "${sfile:-}" ]; do
  sfile="$(trim "${sfile:-}")"
  dfile="$(trim "${dfile:-}")"

  # Skip blank lines and comments
  if [ -z "$sfile" ] || [[ "$sfile" == \#* ]]; then
    continue
  fi
  if [ -z "$dfile" ]; then
    echo "Invalid manifest entry for '$sfile'" >&2
    exit 1
  fi

  src="$dotdir/$sfile"
  dst="$HOME/$dfile"

  if [ ! -e "$src" ]; then
    echo "Missing source file: '$src'" >&2
    exit 1
  fi

  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "OK: ~/$dfile"
  elif [ ! -e "$dst" ] && [ ! -L "$dst" ]; then
    if [ "$mode" = check ]; then
      echo "MISSING: ~/$dfile"
      status=1
    else
      link_file "$src" "$dst"
      echo "LINKED: ~/$dfile -> $src"
    fi
  elif [ -L "$dst" ]; then
    cur="$(readlink "$dst")"
    if [ "$mode" = fix ]; then
      link_file "$src" "$dst"
      echo "FIXED LINK: ~/$dfile -> $src (was $cur)"
    else
      echo "WRONG LINK: ~/$dfile -> $cur (expected $src)"
      status=1
    fi
  else
    if [ "$mode" = fix ]; then
      bak="${dst}.bak.$(date +%Y%m%d-%H%M%S)"
      mv -- "$dst" "$bak"
      link_file "$src" "$dst"
      echo "FIXED CONFLICT: ~/$dfile -> $src (backup: $bak)"
    else
      echo "CONFLICT: ~/$dfile (not a symlink)"
      if [ -f "$dst" ]; then
        if cmp -s "$dst" "$src"; then
          echo "  (identical content)"
        else
          diff -u "$dst" "$src" || true
        fi
      fi
      status=1
    fi
  fi
done < "$dotdir/manifest"

exit "$status"
