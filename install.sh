#!/bin/bash
# Installs the kit into ~/.claude: tools, then skills, then rules.
# Safe to re-run. Only touches what an earlier run of this script installed.
# Exits 1 if any part had a problem. The loader turns that into a clean exit.
set -uo pipefail

src="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
claude="${HOME:-/root}/.claude"
kit="$claude/cloud-kit"
owned="$kit/skills.txt" # names of the skills this script installed
start_mark='<!-- cloud-kit:start -->'
end_mark='<!-- cloud-kit:end -->'
listed="$src/skills/sources.txt"
shelf="$src/skills/shelf.txt"
problems=()
installed=()
shelved=()
SECONDS=0

mkdir -p "$kit" "$claude/skills" || exit 1
touch "$owned"
# Two runs at once would mix up each other's files, so the second waits.
exec 9>"$kit/lock"
flock -w 120 9 || exit 1

problem() {
  problems+=("$1")
  echo "[cloud-kit] $1" >&2
}

# Downloads normally take a few seconds, but one can stall. Give up early and try again.
retry() {
  timeout -k 5 15 "$@" && return
  echo "Trying again after 15 seconds or an error: $*" >&2
  timeout -k 5 40 "$@" && return
  echo "Gave up after 40 seconds or an error: $*" >&2
  return 1
}

install_npm_tools() {
  local missing=() name root
  command -v npm >/dev/null || { echo "npm is not installed" >"$kit/npm.log"; return 1; }
  root="$(npm root -g)"
  while read -r name; do
    [[ -z "$name" || "$name" == \#* ]] && continue
    # Any version counts: another setup step may need the one it installed.
    [ -e "$root/${name%@*}/package.json" ] || missing+=("$name")
  done <"$src/tools/npm.txt"
  [ "${#missing[@]}" -eq 0 ] && return
  timeout -k 5 90 npm install -g --ignore-scripts --no-audit --no-fund "${missing[@]}" >"$kit/npm.log" 2>&1
}

# The packages get a folder of their own, so no other project's Python changes.
install_python_tools() {
  local dir="$kit/python"
  cmp -s "$src/tools/python.txt" "$dir/installed.txt" && "$dir/bin/python" -c 'import weasyprint, pptx' && return
  # A finished older copy waits to one side, and comes back if this fails.
  if [ -e "$dir/installed.txt" ]; then rm -rf "$dir.old" && mv "$dir" "$dir.old"; fi
  rm -rf "$dir"
  if build_python "$dir"; then
    rm -rf "$dir.old"
    return
  fi
  rm -rf "$dir"
  [ ! -e "$dir.old" ] || mv "$dir.old" "$dir"
  return 1
}

build_python() { # build_python folder
  local dir="$1"
  python3 -m venv "$dir" &&
    timeout -k 5 90 "$dir/bin/python" -m pip install -q --disable-pip-version-check --no-deps --only-binary :all: \
      -r "$src/tools/python.txt" &&
    "$dir/bin/python" -c 'import weasyprint, pptx' &&
    cp "$src/tools/python.txt" "$dir/installed.txt"
}

install_tools() {
  local missing=() name
  while read -r name; do
    [[ -z "$name" || "$name" == \#* ]] && continue
    dpkg -s "$name" >/dev/null 2>&1 || missing+=("$name")
  done <"$src/tools/apt.txt"
  [ "${#missing[@]}" -eq 0 ] && return
  export DEBIAN_FRONTEND=noninteractive
  # A failed update is fine when the package lists on disk still work.
  timeout -k 5 45 apt-get update -qq >"$kit/apt.log" 2>&1
  timeout -k 5 60 apt-get install -y -qq --no-install-recommends "${missing[@]}" >>"$kit/apt.log" 2>&1 ||
    problem "Could not install: ${missing[*]} (see $kit/apt.log)"
}

# Runs gstack's own setup, with its skills kept off the skill list and no hooks.
install_gstack() {
  local repo="" commit="" dir="$kit/gstack" config="$kit/gstack/src/bin/gstack-config"
  read -r repo commit < <(grep -v '^#' "$src/tools/gstack.txt")
  if [ -z "$repo" ] || [ "${KIT_GSTACK:-}" = 0 ]; then
    rm -rf "$dir"
    return 0
  fi
  [ "$(cat "$dir/commit" 2>/dev/null)" = "$commit" ] && return
  rm -f "$dir/commit"
  # Its setup hangs in a partial clone, so this one is complete.
  git init -q "$dir/src" &&
    retry git -C "$dir/src" fetch -q --depth 1 "${KIT_SOURCES_URL:-https://github.com}/$repo" "$commit" &&
    git -C "$dir/src" checkout -qf FETCH_HEAD || return 1
  # Turn usage counts off before anything runs, unless someone already chose.
  if [ ! -e "$HOME/.gstack/config.yaml" ]; then
    "$config" set telemetry off && "$config" set update_check false || return 1
  fi
  CI=1 PATH="$PATH:$HOME/.bun/bin" timeout -k 5 75 "$dir/src/setup" --host claude --prefix --pack full -q \
    --no-team --no-browser --no-plan-tune-hooks --no-timeline-stop-hook --no-destructive-guard \
    --no-skill-routing --no-skill-contracts --no-ceo-review-gate --no-harness-auto \
    --claude-install-root "$dir/skills" </dev/null || return 1
  echo "$commit" >"$dir/commit"
}

# Prints "repo commit path name" for each line of the given lists.
list_sources() {
  local repo commit path name
  while read -r repo commit path name; do
    [[ -z "$repo" || "$repo" == \#* ]] && continue
    if [ -z "$name" ]; then
      if [ "$path" = . ]; then name="${repo##*/}"; else name="${path##*/}"; fi
    fi
    echo "$repo $commit $path $name"
  done < <(cat "$@")
}

source_dir() { echo "$kit/sources/${1/\//--}@$2"; } # source_dir repo commit

# Prints the sparse-checkout patterns for one repository: the skill folders the
# kit uses, and the license files in the folders above them.
source_patterns() { # source_patterns repo commit
  local repo commit path name
  while read -r repo commit path name; do
    [ "$repo@$commit" = "$1@$2" ] || continue
    if [ "$path" = . ]; then echo '/*'; else echo "/$path/"; fi
    while [[ "$path" == */* ]]; do
      path="${path%/*}"
      printf '/%s/LICEN[CS]E*\n/%s/COPYING*\n' "$path" "$path"
    done
    printf '/LICEN[CS]E*\n/COPYING*\n'
  done < <(list_sources "$listed" "$shelf")
}

# Downloads one repository at one commit, with only the folders the kit uses.
fetch_source() {
  local repo="$1" commit="$2" dir paths
  dir="$(source_dir "$repo" "$commit")"
  mapfile -t paths < <(source_patterns "$repo" "$commit" | sort -u)
  git init -q "$dir.new" &&
    git -C "$dir.new" remote add origin "${KIT_SOURCES_URL:-https://github.com}/$repo" &&
    git -C "$dir.new" sparse-checkout set --no-cone "${paths[@]}" &&
    retry git -C "$dir.new" fetch -q --depth 1 --filter=blob:none origin "$commit" &&
    retry git -C "$dir.new" checkout -q FETCH_HEAD &&
    mv "$dir.new" "$dir"
}

fetch_sources() {
  local repo commit
  rm -rf "$kit/sources"
  mkdir -p "$kit/sources"
  while read -r repo commit; do
    fetch_source "$repo" "$commit" &
  done < <(list_sources "$listed" "$shelf" | awk '{print $1, $2}' | sort -u)
  wait
}

# Copies to one side first, so a failed copy never replaces a working skill.
copy_skill() { # copy_skill folder target
  local staged="$kit/skill.new" ok=1
  rm -rf "$staged"
  if [ -f "$1/SKILL.md" ] && cp -R "$1" "$staged" && rm -rf "$staged/.git" "$2" && mv "$staged" "$2"; then ok=0; fi
  rm -rf "$staged"
  return "$ok"
}

copy_outside_skill() { # copy_outside_skill repo commit path target
  local root folder="$3" licenses
  root="$(source_dir "$1" "$2")"
  copy_skill "$root/$3" "$4" || return 1
  # Most licenses must travel with the work. If the skill has none, bring the nearest one above it.
  while true; do
    mapfile -t licenses < <(find "$root/$folder" -maxdepth 1 -type f \( -name 'LICEN[CS]E*' -o -name 'COPYING*' \))
    [ "${#licenses[@]}" -gt 0 ] && break
    [ "$folder" = . ] && return
    if [[ "$folder" == */* ]]; then folder="${folder%/*}"; else folder=.; fi
  done
  [ "$folder" = "$3" ] || cp "${licenses[@]}" "$4/"
}

install_skill() { # install_skill name copy-command...
  local name="$1" target="$claude/skills/$1"
  shift
  if [[ " ${wanted[*]} " == *" $name "* ]]; then
    problem "Skipped a second skill named $name"
    return
  fi
  wanted+=("$name")
  if [ -e "$target" ] && ! grep -qxF "$name" "$owned"; then
    problem "Skipped skill $name: $target exists and is not from this kit"
    return
  fi
  if "$@" "$target"; then installed+=("$name"); else problem "Could not install skill $name"; fi
  [ -e "$target" ] && keep+=("$name")
}

install_skills() {
  local dir name repo commit path wanted=() keep=()
  for dir in "$src"/skills/*/; do
    install_skill "$(basename "$dir")" copy_skill "${dir%/}"
  done
  while read -r repo commit path name; do
    install_skill "$name" copy_outside_skill "$repo" "$commit" "$path"
  done < <(list_sources "$listed")
  # Remove skills an earlier run installed that the kit no longer has.
  while read -r name; do
    [[ -z "$name" || " ${wanted[*]} " == *" $name "* ]] || rm -rf "${claude:?}/skills/$name"
  done <"$owned"
  printf '%s\n' "${keep[@]}" >"$owned"
}

install_shelf() {
  local dir name repo commit path wanted=()
  mkdir -p "$kit/shelf"
  while read -r repo commit path name; do
    if [[ " ${wanted[*]} " == *" $name "* ]]; then
      problem "Skipped a second shelf skill named $name"
      continue
    fi
    wanted+=("$name")
    if copy_outside_skill "$repo" "$commit" "$path" "$kit/shelf/$name"; then
      shelved+=("$name")
    else
      problem "Could not install shelf skill $name"
    fi
  done < <(list_sources "$shelf")
  # The shelf belongs to the kit, so anything else in it is left over.
  for dir in "$kit"/shelf/*/; do
    name="$(basename "$dir")"
    [[ " ${wanted[*]} " == *" $name "* ]] || rm -rf "$dir"
  done
}

install_rules() {
  local file="$claude/CLAUDE.md" new="$kit/CLAUDE.md.new" starts ends
  touch "$file"
  starts="$(grep -cxF -- "$start_mark" "$file")"
  ends="$(grep -cxF -- "$end_mark" "$file")"
  if [ "$starts" != "$ends" ] || [ "$starts" -gt 1 ] ||
    { [ "$starts" = 1 ] && [ "$(grep -xF -e "$start_mark" -e "$end_mark" "$file" | head -1)" != "$start_mark" ]; }; then
    problem "Left $file alone: its cloud-kit markers are damaged"
    return
  fi
  {
    awk -v s="$start_mark" -v e="$end_mark" '$0==s{skip=1} !skip{print} $0==e{skip=0}' "$file"
    echo "$start_mark"
    cat "$src/rules/shared.md"
    if [ "${#problems[@]}" -gt 0 ]; then
      printf '\n## Setup had problems\n\nTell the user once, then carry on. The kit-doctor skill explains how to repair it.\n\n'
      printf -- '- %s\n' "${problems[@]}"
    fi
    echo "$end_mark"
  } >"$new"
  if cat "$new" >"$file"; then rm -f "$new"; else problem "Could not write $file"; fi
}

write_report() {
  {
    echo "# Cloud kit report"
    echo
    echo "- Version: $(git -C "$src" log -1 --format='%h, %cs' 2>/dev/null || echo unknown)"
    echo "- Ran: $(date -u +%Y-%m-%dT%H:%M:%SZ), took ${SECONDS}s"
    echo "- Rules: $claude/CLAUDE.md"
    echo "- Skills: ${installed[*]:-none}"
    echo "- Shelf: ${shelved[*]:-none}"
    echo "- gstack: $(cat "$kit/gstack/commit" 2>/dev/null || echo none)"
    echo "- Problems: ${#problems[@]}"
    [ "${#problems[@]}" -gt 0 ] && printf -- '  - %s\n' "${problems[@]}"
  } >"$kit/report.md"
}

fetch_sources &
# Closing 9 keeps anything gstack leaves running from holding the lock.
install_gstack >"$kit/gstack.log" 2>&1 9>&- &
gstack_job=$!
if [ "${KIT_SKIP_TOOLS:-}" != 1 ]; then
  install_npm_tools &
  npm_job=$!
  install_python_tools >"$kit/python.log" 2>&1 &
  python_job=$!
  install_tools
  wait "$npm_job" || problem "Could not install the npm packages (see $kit/npm.log)"
  wait "$python_job" || problem "Could not install the Python packages (see $kit/python.log)"
fi
wait "$gstack_job" || problem "Could not install gstack (see $kit/gstack.log)"
wait
install_skills
install_shelf
rm -rf "$kit/sources"
install_rules
write_report
cat "$kit/report.md"
[ "${#problems[@]}" -eq 0 ]
