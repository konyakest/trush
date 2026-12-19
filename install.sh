#!/usr/bin/env bash
# Copy the trush executable into a bin directory (default: ~/.local/bin).
#
# Usage:
#   ./install.sh
#   PREFIX=/usr/local sudo ./install.sh
set -euo pipefail

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

if [[ -n ${PREFIX-} ]]; then
  prefix=$PREFIX
elif [[ -n ${HOME-} ]]; then
  prefix=$HOME/.local
else
  printf 'install.sh: set PREFIX or HOME first\n' >&2
  exit 1
fi

bindir=$prefix/bin
source=$HERE/trush

if [[ ! -f $source ]]; then
  printf 'install.sh: cannot find %s\n' "$source" >&2
  exit 1
fi

mkdir -p -- "$bindir"
cp -- "$source" "$bindir/trush"
chmod 0755 -- "$bindir/trush"

printf 'Installed trush at %s\n' "$bindir/trush"
case ":$PATH:" in
  *":$bindir:"*) ;;
  *)
    printf 'Note: %s is not in your PATH. Add it to your shell profile, for example:\n' "$bindir"
    printf '  export PATH="%s:$PATH"\n' "$bindir"
    ;;
esac
