#!/usr/bin/env bash
# List the text files in a review scope, one per line, as "<lines>\t<path>".
#
# Usage: scope.sh [--root DIR] [--ignore GLOB]... [--paths-only] [--] [PATH...]
#
# In a git repo: tracked files plus untracked files that are not ignored,
# under the given paths (default: the whole repo). Outside git: every file
# under the paths. Binary files, empty files, and a default set of generated
# or vendored paths are left out. Paths are printed relative to the root.
# Read-only. Works with macOS bash 3.2.
set -euo pipefail

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }

root=""
paths_only=0
ignores=()
paths=()
while [ $# -gt 0 ]; do
  case "$1" in
    --root) root="${2:?--root needs a directory}"; shift 2 ;;
    --ignore) ignores+=("${2:?--ignore needs a glob}"); shift 2 ;;
    --paths-only) paths_only=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; while [ $# -gt 0 ]; do paths+=("$1"); shift; done ;;
    -*) echo "scope.sh: unknown option $1" >&2; exit 2 ;;
    *) paths+=("$1"); shift ;;
  esac
done

if [ -z "$root" ]; then
  root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
fi
cd "$root"

# Generated, vendored, and lock files: never worth a reviewer's context.
default_ignores=(
  '.git/*' 'node_modules/*' '*/node_modules/*' 'vendor/*' '*/vendor/*'
  'dist/*' '*/dist/*' 'build/*' '*/build/*' '.venv/*' '*/.venv/*'
  '__pycache__/*' '*/__pycache__/*' '.terraform/*' '*/.terraform/*'
  '*.lock' '*-lock.json' '*.lock.hcl' '*.min.js' '*.min.css' '*.map'
  '*.snap' '*.svg' '*.pb.go' '*_pb2.py'
)

ignored() {
  local f="$1" g
  for g in "${default_ignores[@]}" ${ignores[@]+"${ignores[@]}"}; do
    # shellcheck disable=SC2254  # the glob is meant to be a pattern
    case "$f" in
      $g|$g/*) return 0 ;;
    esac
  done
  return 1
}

list() {
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -c core.quotePath=false ls-files -z -co --exclude-standard -- ${paths[@]+"${paths[@]}"}
  elif [ ${#paths[@]} -eq 0 ]; then
    find . -type f -print0
  else
    find "${paths[@]}" -type f -print0
  fi
}

list | while IFS= read -r -d '' f; do
  f="${f#./}"
  [ -f "$f" ] || continue          # deleted in the working tree, or a submodule
  [ -s "$f" ] || continue          # empty
  ignored "$f" && continue
  # Text check: grep -I treats a file with a NUL byte as non-matching.
  LC_ALL=C grep -Iq . "$f" 2>/dev/null || continue
  if [ "$paths_only" -eq 1 ]; then
    printf '%s\n' "$f"
  else
    n="$(wc -l < "$f" | tr -d ' ')"
    printf '%s\t%s\n' "$n" "$f"
  fi
done
