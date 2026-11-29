#!/usr/bin/env bash
# setup-machine.sh — run once on a new machine (owner, 2026-11-29).
#
#   /path/to/TechieFlow/setup-machine.sh
#
# 1. Puts `tfyolo` (Claude Code with YOLO on, typed inside a TechieFlow project) and the OpenCode
#    folder on PATH (so `opencode --auto` answers) into the profile of this machine's login shell:
#    ~/.zshrc for zsh, ~/.bash_profile for bash on a Mac, ~/.bashrc for bash elsewhere (WSL, Linux).
#    It writes one block between two marker lines, the block .tfcore/utils/tf-yolo-alias.sh owns;
#    a second run replaces that block whole, so running it twice does no harm.
# 2. Checks that node, dotnet, claude and opencode are there, one line each, and says how to get
#    what is missing. It installs nothing.
# It changes nothing else. TF_HOME=<folder> uses that folder as home (the tests use a throw-away one).
# Exit 0 when the profile is written, whatever is missing; 1 when the profile cannot be written.

# Run under bash, whichever shell started this file (see update-framework.sh for why).
if [ -n "${ZSH_VERSION:-}" ]; then
  case "${ZSH_EVAL_CONTEXT:-}" in *:file*) echo "Run this script, do not source it: bash $0" >&2; return 2 ;; esac
fi
if [ -z "${BASH_VERSION:-}" ] || case ":${SHELLOPTS:-}:" in *:posix:*) true ;; *) false ;; esac; then
  exec /usr/bin/env bash "$0" "$@"
fi

set -u
TEMPLATE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="${TF_HOME:-$HOME}"
OS="$(uname -s)"

shell_name="$(basename "${SHELL:-}")"
if [[ -z "$shell_name" && "$OS" == Darwin ]]; then shell_name=zsh; fi
case "$shell_name" in
  zsh)  profile="$HOME_DIR/.zshrc" ;;
  bash) if [[ "$OS" == Darwin ]]; then profile="$HOME_DIR/.bash_profile"; else profile="$HOME_DIR/.bashrc"; fi ;;
  *)    profile="$HOME_DIR/.profile"
        echo "note: login shell '${shell_name:-unknown}' is neither zsh nor bash; writing $profile" ;;
esac

TF_HOME="$HOME_DIR" TF_PROFILE="$profile" bash "$TEMPLATE/.tfcore/utils/tf-yolo-alias.sh" install >/dev/null 2>&1
if ! grep -qxF "# >>> TechieFlow tfyolo >>>" "$profile" 2>/dev/null; then
  echo "could not write $profile (does $HOME_DIR exist and can you write to it?)" >&2; exit 1
fi
echo "profile: $profile has tfyolo and the OpenCode folder on PATH (open a new terminal to use them)"

# ---- the four tools: found where a new terminal will find them, not only on this PATH
look() {  # look <name> <extra folders...>: the path it runs from, or nothing
  local name="$1" dir; shift
  command -v "$name" 2>/dev/null && return 0
  for dir in "$@"; do [[ -x "$dir/$name" ]] && { echo "$dir/$name"; return 0; }; done
  return 1
}
report() {  # report <name> <how to get it> <extra folders...>
  local name="$1" how="$2" at; shift 2
  if at="$(look "$name" "$@")"; then echo "ok       $name ($at)"; else echo "missing  $name: $how"; fi
}

if [[ "$OS" == Darwin ]]; then
  node_how="install from https://nodejs.org (or: brew install node)"
  dotnet_how="install the SDK from https://dotnet.microsoft.com/download (or: brew install --cask dotnet-sdk)"
else
  node_how="install from https://nodejs.org (on Ubuntu/WSL: sudo apt-get install -y nodejs npm)"
  dotnet_how="install the SDK from https://dotnet.microsoft.com/download (on Ubuntu/WSL: https://learn.microsoft.com/dotnet/core/install/linux)"
fi
report node   "$node_how"   /opt/homebrew/bin /usr/local/bin
report dotnet "$dotnet_how" "$HOME_DIR/.dotnet" /usr/local/share/dotnet /opt/homebrew/bin /usr/local/bin
report claude "curl -fsSL https://claude.ai/install.sh | bash" "$HOME_DIR/.local/bin" "$HOME_DIR/.claude/local"
report opencode "curl -fsSL https://opencode.ai/v2/install | bash" "$HOME_DIR/.opencode/bin"
exit 0
