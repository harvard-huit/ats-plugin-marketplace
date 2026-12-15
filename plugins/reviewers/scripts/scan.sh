#!/usr/bin/env bash
# Run the static scanners that are installed (ShellCheck, Semgrep) over a
# review target and print their hits as one JSON object on stdout.
#
# Usage:
#   scan.sh diff  --base REF --head REF|INDEX|WORKTREE [--root DIR]
#   scan.sh files [--root DIR] [--ignore GLOB]... [--max-hits N] [--] [PATH...]
#
# diff:  scans the files the change touches, on both sides, and prints only
#        the hits the change introduces: a hit on a line the diff added, or a
#        hit whose (rule, file, line text) occurs more often than on the base.
# files: scans every text file in scope (see scope.sh) and prints every hit,
#        worst level first, at most --max-hits of them (default 400).
#
# A scanner that is not installed is reported as "missing", never an error.
# Nothing under review is executed. The source text of a flagged line never
# reaches stdout, and messages from secret-detection rules are withheld.
# Semgrep fetches its rule packs from the registry (network) with metrics off;
# set REVIEWERS_SEMGREP_CONFIG to a space-separated list to change the packs.
# Exit: 0 scanned (hits or not), 2 usage, 3 jq missing. bash 3.2 compatible.
set -euo pipefail

usage() { sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; }
die() { echo "scan.sh: $*" >&2; exit 2; }
note() { echo "scan.sh: $*" >&2; }

here="$(cd "$(dirname "$0")" && pwd)"

if ! command -v jq >/dev/null 2>&1; then
  echo '{"error":"jq is not installed; the scanners perspective needs it"}'
  exit 3
fi

mode="${1:-}"
case "$mode" in
  diff|files) shift ;;
  -h|--help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

root=""
base=""
head=""
max_hits=400
scope_args=()
while [ $# -gt 0 ]; do
  case "$1" in
    --root) root="${2:?--root needs a directory}"; shift 2 ;;
    --base) base="${2:?--base needs a ref}"; shift 2 ;;
    --head) head="${2:?--head needs a ref, INDEX, or WORKTREE}"; shift 2 ;;
    --max-hits) max_hits="${2:?--max-hits needs a number}"; shift 2 ;;
    --ignore) scope_args+=(--ignore "${2:?--ignore needs a glob}"); shift 2 ;;
    -h|--help) usage; exit 0 ;;
    --) scope_args+=(--); shift; while [ $# -gt 0 ]; do scope_args+=("$1"); shift; done ;;
    -*) die "unknown option $1" ;;
    *) scope_args+=("$1"); shift ;;
  esac
done
case "$max_hits" in ''|*[!0-9]*) die "--max-hits must be a number" ;; esac

if [ -z "$root" ]; then
  root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
fi
root="$(cd "$root" && pwd)"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/reviewers-scan.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

semgrep_configs="${REVIEWERS_SEMGREP_CONFIG:-p/security-audit p/owasp-top-ten}"

have_shellcheck=0; shellcheck_version=""
if command -v shellcheck >/dev/null 2>&1; then
  have_shellcheck=1
  shellcheck_version="$(shellcheck --version 2>/dev/null | awk '/^version:/ {print $2}')"
fi
have_semgrep=0; semgrep_version=""
if command -v semgrep >/dev/null 2>&1; then
  have_semgrep=1
  semgrep_version="$(semgrep --version 2>/dev/null | head -n 1)"
fi

# shell_files: stdin is a newline-separated list of paths relative to the
# current directory; prints the ones that are sh, bash, dash, or ksh scripts,
# by extension or by #! line. LC_ALL=C so awk does not stop at a binary file.
shell_files() {
  # shellcheck disable=SC2016  # $0 belongs to awk
  tr '\n' '\0' | LC_ALL=C xargs -0 awk '
    FNR == 1 {
      if (FILENAME ~ /\.(sh|bash|ksh|dash)$/ ||
          $0 ~ /^#![ \t]*[^ \t]*(\/|env[ \t]+)(ba|da|k)?sh([ \t]|$)/) print FILENAME
      nextfile
    }' 2>/dev/null || true
}

# run_scanners DIR LIST OUT: scan the files named in LIST (relative to DIR)
# from inside DIR. Writes {"hits":[...],"status":{...}} to OUT.
run_scanners() {
  local dir="$1" list="$2" out="$3" w
  w="$(mktemp -d "$tmp/run.XXXXXX")"
  echo '[]' > "$w/sc.json"; echo '[]' > "$w/sg.json"; echo '[]' > "$w/unparsed.json"
  local sc_status="missing" sg_status="missing" n_shell=0 n_all=0
  n_all="$(grep -c . "$list" || true)"
  (cd "$dir" && shell_files < "$list") > "$w/shell.list"
  n_shell="$(grep -c . "$w/shell.list" || true)"

  if [ "$have_shellcheck" -eq 1 ]; then
    if [ "$n_shell" -eq 0 ]; then
      sc_status="nothing-to-scan"
    else
      # Exit 1 means findings. -S info: SC2086 (unquoted expansion) is info
      # level. --norc: a .shellcheckrc in the code under review must not be
      # able to switch checks off.
      (cd "$dir" && tr '\n' '\0' < "$w/shell.list" |
        xargs -0 shellcheck --norc -f json1 -S info -e SC1091 -- ) > "$w/sc.raw" 2> "$w/sc.err" || true
      if jq -s '[.[].comments[]? | {scanner: "shellcheck", rule: ("SC" + (.code | tostring)),
                 level: .level, file: .file, line: .line, message: .message}]' \
           "$w/sc.raw" > "$w/sc.json" 2>/dev/null && [ -s "$w/sc.raw" ]; then
        sc_status="ran"
      else
        echo '[]' > "$w/sc.json"; sc_status="failed"
        note "shellcheck failed: $(head -n 2 "$w/sc.err" | tr '\n' ' ')"
      fi
    fi
  fi

  if [ "$have_semgrep" -eq 1 ]; then
    if [ "$n_all" -eq 0 ]; then
      sg_status="nothing-to-scan"
    else
      local cfg=() c
      for c in $semgrep_configs; do cfg+=(--config "$c"); done
      : > "$w/sg.raw"
      local ok=1
      (cd "$dir" && tr '\n' '\0' < "$list" |
        xargs -0 -n 400 semgrep scan --json --quiet --metrics=off --disable-version-check \
          --timeout 20 "${cfg[@]}" -- ) >> "$w/sg.raw" 2> "$w/sg.err" || ok=0
      if [ "$n_shell" -gt 0 ]; then
        # r/bash skips extensionless scripts unless they are named one by
        # one with --scan-unknown-extensions.
        (cd "$dir" && tr '\n' '\0' < "$w/shell.list" |
          xargs -0 -n 400 semgrep scan --json --quiet --metrics=off --disable-version-check \
            --timeout 20 --config r/bash --scan-unknown-extensions -- ) >> "$w/sg.raw" 2>> "$w/sg.err" || ok=0
      fi
      # The message of a secret-detection rule can quote the match; withhold
      # it. extra.lines and metavars (the matched source) are never copied.
      if [ -s "$w/sg.raw" ] && jq -s '
            [.[].results[]? | {scanner: "semgrep", rule: .check_id,
               level: ((.extra.severity // "info") | ascii_downcase),
               file: .path, line: .start.line,
               message: (if (.check_id | test("secret|credential|password|token|private.key|api.key"; "i"))
                         then "(message withheld: the rule matches secret material)"
                         else ((.extra.message // "") | gsub("\\s+"; " ") | .[0:400]) end)}]
            | unique_by([.rule, .file, .line])' "$w/sg.raw" > "$w/sg.json" 2>/dev/null; then
        jq -s '[.[].errors[]? | .path? // empty] | unique' "$w/sg.raw" > "$w/unparsed.json" 2>/dev/null ||
          echo '[]' > "$w/unparsed.json"
        if [ "$ok" -eq 1 ]; then sg_status="ran"; else sg_status="partial"; fi
      else
        echo '[]' > "$w/sg.json"; sg_status="failed"
        note "semgrep failed: $(grep -v '^$' "$w/sg.err" | head -n 2 | tr '\n' ' ')"
      fi
    fi
  fi

  jq -n --slurpfile sc "$w/sc.json" --slurpfile sg "$w/sg.json" --slurpfile un "$w/unparsed.json" \
     --arg scs "$sc_status" --arg sgs "$sg_status" --argjson nshell "$n_shell" --argjson nall "$n_all" '
    {hits: ($sc[0] + $sg[0] | map(.file |= ltrimstr("./"))),
     status: {shellcheck: {status: $scs, files: $nshell},
              semgrep: {status: $sgs, files: $nall, shell_files: $nshell, unparsed: $un[0]}}}' > "$out"
}

# add_keys DIR IN OUT: give each hit a line-independent key, (scanner, rule,
# file, text of the flagged line without whitespace). The text stays in temp
# files and is dropped before anything is printed.
add_keys() {
  local dir="$1" in="$2" out="$3"
  jq -r '.hits | to_entries[] | [.key, .value.file, .value.line] | @tsv' "$in" > "$tmp/need.tsv"
  (cd "$dir" && LC_ALL=C awk -F'\t' '
    { k = $2 SUBSEP $3
      need[k] = (k in need) ? need[k] "," $1 : $1
      if (!($2 in seen)) { seen[$2] = 1; order[++nf] = $2 } }
    END {
      for (i = 1; i <= nf; i++) {
        f = order[i]; n = 0
        while ((getline l < f) > 0) {
          n++; k = f SUBSEP n
          if (k in need) {
            gsub(/[ \t\r]/, "", l)
            m = split(need[k], ids, ",")
            for (j = 1; j <= m; j++) print ids[j] "\t" l
          }
        }
        close(f)
      }
    }' "$tmp/need.tsv") > "$tmp/texts.tsv"
  jq --rawfile t "$tmp/texts.tsv" '
    ($t | split("\n") | map(select(length > 0) | split("\t") | {key: .[0], value: (.[1:] | join(" "))})
        | from_entries) as $tx
    | .hits |= (to_entries | map(.value + {key: ([.value.scanner, .value.rule, .value.file,
                                               ($tx[(.key | tostring)] // "")] | join("|"))}))' \
    "$in" > "$out"
}

level_rank='def rank: {"error": 0, "critical": 0, "high": 0, "warning": 1, "medium": 1,
                       "info": 2, "low": 2, "style": 3}[.level] // 2;'

emit() {  # emit MODE RESULT_JSON [extra jq args...]: the final object
  local m="$1" res="$2"; shift 2
  jq --arg mode "$m" --arg scv "$shellcheck_version" --arg sgv "$semgrep_version" \
     --arg cfgs "$semgrep_configs" --argjson max "$max_hits" "$@" "$level_rank"'
    (.hits | sort_by([rank, .file, .line])) as $all
    | {mode: $mode,
       scanners: {
         shellcheck: (.status.shellcheck + (if $scv != "" then {version: $scv} else {} end)),
         semgrep: (.status.semgrep + (if $sgv != "" then {version: $sgv, configs: (($cfgs | split(" "))
                    + (if (.status.semgrep.shell_files // 0) > 0 then ["r/bash (shell scripts only)"] else [] end))} else {} end))},
       counts: {hits: ($all | length),
                by_rule: ($all | group_by(.rule) | map({rule: .[0].rule, n: length}) | sort_by(-.n))},
       hits: ($all[0:$max]),
       truncated: ([($all | length) - $max, 0] | max)}
    + (if $mode == "diff" then {preexisting: (.pre // 0)} else {} end)' "$res"
}

summary() {  # one human line on stderr
  jq -r '"scan.sh: \(.mode): \(.counts.hits) hit(s)"
         + (if .mode == "diff" then " introduced, \(.preexisting) already on the base" else "" end)
         + "; shellcheck \(.scanners.shellcheck.status), semgrep \(.scanners.semgrep.status)"' "$1" >&2
}

if [ "$mode" = "files" ]; then
  "$here/scope.sh" --root "$root" --paths-only ${scope_args[@]+"${scope_args[@]}"} > "$tmp/files.list"
  run_scanners "$root" "$tmp/files.list" "$tmp/res.json"
  emit files "$tmp/res.json" > "$tmp/out.json"
  summary "$tmp/out.json"
  cat "$tmp/out.json"
  exit 0
fi

# ---- diff mode ----
[ -n "$base" ] || die "diff needs --base"
[ -n "$head" ] || die "diff needs --head"
git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "$root is not a git repository"
git -C "$root" rev-parse --verify --quiet "$base^{tree}" >/dev/null || die "base $base is not a tree in this repo"

g() { git -C "$root" -c core.quotePath=false "$@"; }
case "$head" in
  WORKTREE) diff_args=("$base") ;;
  INDEX) diff_args=(--cached "$base") ;;
  *) g rev-parse --verify --quiet "$head^{tree}" >/dev/null || die "head $head is not a tree in this repo"
     diff_args=("$base" "$head") ;;
esac

mkdir -p "$tmp/base" "$tmp/head"
: > "$tmp/base.list"; : > "$tmp/head.list"

put_base() {  # put_base OLD_PATH AS_PATH: base content under the head's name
  mkdir -p "$tmp/base/$(dirname "$2")"
  if g show "$base:$1" > "$tmp/base/$2" 2>/dev/null; then printf '%s\n' "$2" >> "$tmp/base.list"
  else rm -f "$tmp/base/$2"; fi
}
put_head() {
  mkdir -p "$tmp/head/$(dirname "$1")"
  local ok=0
  case "$head" in
    WORKTREE) if [ -f "$root/$1" ] && cp "$root/$1" "$tmp/head/$1" 2>/dev/null; then ok=1; fi ;;
    INDEX) if g show ":$1" > "$tmp/head/$1" 2>/dev/null; then ok=1; fi ;;
    *) if g show "$head:$1" > "$tmp/head/$1" 2>/dev/null; then ok=1; fi ;;
  esac
  if [ "$ok" -eq 1 ]; then printf '%s\n' "$1" >> "$tmp/head.list"; else rm -f "$tmp/head/$1"; fi
}

# Renamed files are exported on the base side under their new name, so a
# rename alone introduces nothing.
g diff --name-status -M -z "${diff_args[@]}" > "$tmp/names.z"
while IFS= read -r -d '' st; do
  case "$st" in
    R*|C*) IFS= read -r -d '' old; IFS= read -r -d '' new
           put_base "$old" "$new"; put_head "$new" ;;
    A*) IFS= read -r -d '' p; put_head "$p" ;;
    D*) IFS= read -r -d '' p ;;
    *) IFS= read -r -d '' p; put_base "$p" "$p"; put_head "$p" ;;
  esac
done < "$tmp/names.z"

# Lines the diff added, as {"path": {"12": true}}.
g diff -U0 -M "${diff_args[@]}" | awk '
  /^\+\+\+ / { f = substr($0, 5); sub(/\t$/, "", f); sub(/^b\//, "", f); next }
  /^@@ / {
    split($0, a, " "); r = a[3]; sub(/^\+/, "", r)
    n = split(r, b, ","); start = b[1] + 0; len = (n > 1) ? b[2] + 0 : 1
    for (i = 0; i < len; i++) print f "\t" (start + i)
  }' | jq -R -n 'reduce inputs as $l ({}; ($l | split("\t")) as $p | .[$p[0]][$p[1]] = true)' > "$tmp/added.json"

run_scanners "$tmp/base" "$tmp/base.list" "$tmp/base.res"
run_scanners "$tmp/head" "$tmp/head.list" "$tmp/head.res"
add_keys "$tmp/base" "$tmp/base.res" "$tmp/base.keyed"
add_keys "$tmp/head" "$tmp/head.res" "$tmp/head.keyed"

jq -n --slurpfile h "$tmp/head.keyed" --slurpfile b "$tmp/base.keyed" --slurpfile added "$tmp/added.json" '
  ($b[0].hits | map(.key) | group_by(.) | map({key: .[0], value: length}) | from_entries) as $bc
  | reduce $h[0].hits[] as $x ({seen: {}, out: [], pre: 0};
      if ($added[0][$x.file][($x.line | tostring)] // false)
      then .out += [($x | del(.key)) + {introduced: "added-line"}]
      else .seen[$x.key] = ((.seen[$x.key] // 0) + 1)
        | if .seen[$x.key] > ($bc[$x.key] // 0)
          then .out += [($x | del(.key)) + {introduced: "new-hit"}]
          else .pre += 1 end
      end)
  | {hits: .out, pre: .pre, status: $h[0].status}' > "$tmp/res.json"

emit diff "$tmp/res.json" > "$tmp/out.json"
summary "$tmp/out.json"
cat "$tmp/out.json"
