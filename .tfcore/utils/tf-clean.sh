#!/usr/bin/env bash
# tf-clean.sh — the framework's one clean-up tool: removes scratch folders (or files) under this project's own
# tests/.artifacts, and nothing else (owner, 11 Dec 2026).
#
#   bash .tfcore/utils/tf-clean.sh <path under tests/.artifacts> [<path> ...]
#
# Why: an agent's `rm -rf` on a path worked out at run time made Claude Code ask the owner every time. The guard
# (tf_guard.py, block-git.sh) now refuses any rm by an agent and names this tool; the installer's allowed list
# carries it, so it never asks. Give literal paths, never a $VARIABLE.
#
# A path is relative to the project root (two folders above this file) or absolute. It is removed only when its real
# path (symlinks resolved) is strictly inside <project>/tests/.artifacts: never that folder itself, never a path
# holding `..`, never anything a symlink leads out to (a symlink inside is removed as a link, not followed). If any
# path is refused, nothing is removed: one line per refusal on stderr, exit 2. A path that does not exist is fine.
# One line per removal. Exit 0 when every path was removed or absent.
set -u
source "$(dirname "${BASH_SOURCE[0]}")/tf-portable.sh"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
ART="$(cd -P "$ROOT/tests/.artifacts" 2>/dev/null && pwd)"

if [ $# -eq 0 ]; then
  echo "tf-clean: name what to remove: bash .tfcore/utils/tf-clean.sh tests/.artifacts/<folder>" >&2; exit 2
fi

refused=0; todo=()
for p in "$@"; do
  why=""
  case "/$p/" in */../*) why="a path with .. is not taken" ;; esac
  [ -z "$p" ] && why="an empty path"
  case "$p" in /*) abs="$p" ;; *) abs="$ROOT/$p" ;; esac
  if [ -z "$why" ] && [ ! -e "$abs" ] && [ ! -L "$abs" ]; then
    case "$abs" in "$ROOT/tests/.artifacts/"?*|"${ART:-/nonexistent}/"?*) echo "tf-clean: nothing at $p"; continue ;; esac
    why="it is not inside tests/.artifacts of $ROOT"
  fi
  if [ -z "$why" ]; then
    parent="$(cd -P "$(dirname "$abs")" 2>/dev/null && pwd)"
    real="$(tf_realpath "$abs" 2>/dev/null)"
    if [ -z "$ART" ]; then why="this project has no tests/.artifacts folder"
    elif [ -z "$parent" ] || [ -z "$real" ]; then why="its real path cannot be read"
    elif [ "$real" = "$ART" ]; then why="tests/.artifacts itself is never removed, only what is inside it"
    else
      case "$parent/" in "$ART"/*) ;; *) why="it is not inside tests/.artifacts of $ROOT" ;; esac
      case "$real" in "$ART"/*) ;; *) why="${why:-it leads outside tests/.artifacts (to $real)}" ;; esac
    fi
  fi
  if [ -n "$why" ]; then
    echo "tf-clean: refused $p: $why. Nothing was removed." >&2; refused=1
  else
    todo+=("$abs")
  fi
done
[ $refused -eq 1 ] && exit 2

rc=0
for abs in ${todo[@]+"${todo[@]}"}; do
  if [ -L "$abs" ]; then rm -f "$abs"; else rm -rf "$abs"; fi
  if [ -e "$abs" ] || [ -L "$abs" ]; then echo "tf-clean: could not remove ${abs#$ROOT/}" >&2; rc=1
  else echo "removed ${abs#$ROOT/}"; fi
done
exit $rc
