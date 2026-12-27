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
problems=()
installed=()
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

# Prints "repo commit path name" for each line of skills/sources.txt.
list_sources() {
  local repo commit path name
  while read -r repo commit path name; do
    [[ -z "$repo" || "$repo" == \#* ]] && continue
    if [ -z "$name" ]; then
      if [ "$path" = . ]; then name="${repo##*/}"; else name="${path##*/}"; fi
    fi
    echo "$repo $commit $path $name"
  done <"$src/skills/sources.txt"
}

source_dir() { echo "$kit/sources/${1/\//--}@$2"; } # source_dir repo commit

# Downloads one repository at one commit, with only the folders the kit uses.
fetch_source() {
  local repo="$1" commit="$2" dir paths
  dir="$(source_dir "$repo" "$commit")"
  mapfile -t paths < <(list_sources | awk -v r="$repo" -v c="$commit" '$1==r && $2==c {print $3 == "." ? "/*" : "/" $3 "/"}')
  git init -q "$dir.new" &&
    git -C "$dir.new" remote add origin "${KIT_SOURCES_URL:-https://github.com}/$repo" &&
    git -C "$dir.new" sparse-checkout set --no-cone "${paths[@]}" &&
    timeout -k 5 45 git -C "$dir.new" fetch -q --depth 1 --filter=blob:none origin "$commit" &&
    timeout -k 5 45 git -C "$dir.new" checkout -q FETCH_HEAD &&
    mv "$dir.new" "$dir"
}

fetch_sources() {
  local repo commit
  rm -rf "$kit/sources"
  mkdir -p "$kit/sources"
  while read -r repo commit; do
    fetch_source "$repo" "$commit" &
  done < <(list_sources | awk '{print $1, $2}' | sort -u)
  wait
}

install_skill() { # install_skill name folder
  local name="$1" dir="$2" target="$claude/skills/$1" staged="$kit/skill.new"
  if [[ " ${wanted[*]} " == *" $name "* ]]; then
    problem "Skipped a second skill named $name"
    return
  fi
  wanted+=("$name")
  if [ -e "$target" ] && ! grep -qxF "$name" "$owned"; then
    problem "Skipped skill $name: $target exists and is not from this kit"
    return
  fi
  # Copy to one side first, so a failed copy never replaces a working skill.
  rm -rf "$staged"
  if [ -f "$dir/SKILL.md" ] && cp -R "$dir" "$staged" && rm -rf "$staged/.git" "$target" && mv "$staged" "$target"; then
    installed+=("$name")
  else
    problem "Could not install skill $name"
  fi
  rm -rf "$staged"
  [ -e "$target" ] && keep+=("$name")
}

install_skills() {
  local dir name repo commit path wanted=() keep=()
  for dir in "$src"/skills/*/; do
    install_skill "$(basename "$dir")" "${dir%/}"
  done
  while read -r repo commit path name; do
    install_skill "$name" "$(source_dir "$repo" "$commit")/$path"
  done < <(list_sources)
  # Remove skills an earlier run installed that the kit no longer has.
  while read -r name; do
    [[ -z "$name" || " ${wanted[*]} " == *" $name "* ]] || rm -rf "${claude:?}/skills/$name"
  done <"$owned"
  printf '%s\n' "${keep[@]}" >"$owned"
  rm -rf "$kit/sources"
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
    echo "- Problems: ${#problems[@]}"
    [ "${#problems[@]}" -gt 0 ] && printf -- '  - %s\n' "${problems[@]}"
  } >"$kit/report.md"
}

fetch_sources &
[ "${KIT_SKIP_TOOLS:-}" = 1 ] || install_tools
wait
install_skills
install_rules
write_report
cat "$kit/report.md"
[ "${#problems[@]}" -eq 0 ]
