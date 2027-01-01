#!/bin/bash
# Checks the kit's files, then runs the real loader against throwaway home folders.
# Installs no packages and leaves your own ~/.claude alone.
set -uo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export KIT_SKIP_TOOLS=1
failed=0

check() { # check "what should be true" command...
  local what="$1"
  shift
  if "$@" >/dev/null 2>&1; then echo "ok    $what"; else
    echo "FAIL  $what"
    failed=1
  fi
}
# shellcheck disable=SC2317 # called through check
lacks() { ! grep -q "$@"; }
# shellcheck disable=SC2317
gone() { [ ! -e "$1" ]; }

# The loader waits between retries. Skip the waiting here.
mkdir "$tmp/bin" && printf '#!/bin/sh\n' >"$tmp/bin/sleep" && chmod +x "$tmp/bin/sleep"
export PATH="$tmp/bin:$PATH"

# A git copy of the working tree, so uncommitted changes are tested too.
# The kit's real outside skills are left out, so the tests need no network.
repo="$tmp/repo"
mkdir "$repo"
(cd "$root" && tar cf - --exclude=.git .) | tar xf - -C "$repo"
: >"$repo/skills/sources.txt"
: >"$repo/skills/shelf.txt"
: >"$repo/tools/gstack.txt"
export KIT_SOURCES_URL="file://$tmp"
commit() { git -C "$repo" add -A && git -C "$repo" -c user.name=t -c user.email=t@example.com commit -qm "$1"; }
git -C "$repo" init -q -b main && commit start

load() { HOME="$1" KIT_REPO="${2:-file://$repo}" KIT_REF=main bash "$root/loader.sh" >"$tmp/out" 2>&1; }
new_home() {
  home="$tmp/$1"
  claude="$home/.claude"
  mkdir -p "$claude"
}
blocks() { grep -c 'cloud-kit:start' "$claude/CLAUDE.md"; }

echo "# Files"
check "loader fits the 100-line limit for proposing it from a session" [ "$(wc -l <"$root/loader.sh")" -le 100 ]
check "loader lines are at most 200 bytes" [ "$(LC_ALL=C awk '{print length}' "$root/loader.sh" | sort -n | tail -1)" -le 200 ]
check "shared rules stay under 80 lines" [ "$(wc -l <"$root/rules/shared.md")" -le 80 ]
check "at most 10 skills" [ "$(find "$root/skills" -name SKILL.md | wc -l)" -le 10 ]
for file in "$root"/skills/*/SKILL.md; do
  name="$(basename "$(dirname "$file")")"
  description="$(sed -n 's/^description: //p' "$file" | head -1)"
  check "$name: first line opens the front matter" [ "$(head -1 "$file")" = --- ]
  check "$name: name matches its folder" [ "$(sed -n 's/^name: //p' "$file" | head -1)" = "$name" ]
  check "$name: description is 1 to 250 characters" [ "${#description}" -ge 1 -a "${#description}" -le 250 ]
done

# An environment's own setup script may install the same packs. A kit skill with
# the same name would take the place of the pack's.
mapfile -t pack_names < <(awk '!/^#/ && NF {n = $4; if (n == "") {n = $3 == "." ? $1 : $3; sub(".*/", "", n)} print n}' "$root/skills/shelf.txt")
for file in "$root"/skills/*/SKILL.md; do
  name="$(basename "$(dirname "$file")")"
  check "$name: no pack has a skill with this name" lacks -xF "$name" <(printf '%s\n' "${pack_names[@]}")
done

mapfile -t sources < <(grep -hv '^#' "$root/skills/sources.txt" "$root/skills/shelf.txt")
check "gstack is one pinned repository, or none" lacks -vxE '#.*|[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+ +[0-9a-f]{40}' "$root/tools/gstack.txt"
check "gstack has at most one line" [ "$(grep -cv '^#' "$root/tools/gstack.txt")" -le 1 ]
for line in "${sources[@]}"; do
  check "source is well formed: $line" grep -qxE '[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+ +[0-9a-f]{40} +[A-Za-z0-9_./-]+( +[a-z0-9-]+)?' <<<"$line"
  check "its repository is named in the loader: ${line%% *}" grep -qiE "github.com/${line%% *}( |$)" "$root/loader.sh"
  check "source stays inside its repository: $line" lacks -F '..' <<<"$line"
done

check "every npm package has an exact version" lacks -vE '^#|^(@[a-z0-9._-]+/)?[a-z0-9._-]+@[0-9]+\.[0-9]+\.[0-9]+$' "$root/tools/npm.txt"
check "every Python package has an exact version" lacks -vE '^#|^[A-Za-z0-9._-]+==[0-9]+(\.[0-9]+)+$' "$root/tools/python.txt"

echo "# First run"
new_home first
echo "my own rule" >"$claude/CLAUDE.md"
check "exits 0" load "$home"
check "rules are installed" grep -q "Shared working rules" "$claude/CLAUDE.md"
check "existing CLAUDE.md text is kept" grep -qx "my own rule" "$claude/CLAUDE.md"
check "every skill is installed" [ "$(find "$claude/skills" -name SKILL.md | wc -l)" -eq "$(find "$root/skills" -name SKILL.md | wc -l)" ]
check "report shows no problems" grep -qx -- "- Problems: 0" "$claude/cloud-kit/report.md"

echo "# Second run"
cp "$claude/CLAUDE.md" "$tmp/before"
check "exits 0" load "$home"
check "CLAUDE.md is unchanged" cmp "$tmp/before" "$claude/CLAUDE.md"
check "still no problems" grep -qx -- "- Problems: 0" "$claude/cloud-kit/report.md"

echo "# Kit changes"
git -C "$repo" rm -rq skills/handover
echo "- A new rule" >>"$repo/rules/shared.md"
commit change
load "$home"
check "new rule arrives" grep -qx -- "- A new rule" "$claude/CLAUDE.md"
check "there is still one block of rules" [ "$(blocks)" -eq 1 ]
check "removed skill goes away" gone "$claude/skills/handover"

echo "# Someone else's skill has the same name"
new_home clash
mkdir -p "$claude/skills/prove-it" && echo mine >"$claude/skills/prove-it/SKILL.md"
check "exits 0" load "$home"
check "their skill is untouched" grep -qx mine "$claude/skills/prove-it/SKILL.md"
check "the session is told" grep -q "Skipped skill prove-it" "$claude/CLAUDE.md"
load "$home"
check "their skill survives a second run" grep -qx mine "$claude/skills/prove-it/SKILL.md"

echo "# Damaged markers"
new_home damaged
printf '<!-- cloud-kit:start -->\nkeep me\n' >"$claude/CLAUDE.md"
check "exits 0" load "$home"
check "CLAUDE.md is left alone" [ "$(cat "$claude/CLAUDE.md")" = $'<!-- cloud-kit:start -->\nkeep me' ]
check "report says so" grep -q "markers are damaged" "$claude/cloud-kit/report.md"

new_home reversed
printf '<!-- cloud-kit:end -->\n<!-- cloud-kit:start -->\nkeep me\n' >"$claude/CLAUDE.md"
load "$home"
check "markers in the wrong order are left alone too" grep -qx "keep me" "$claude/CLAUDE.md"

echo "# A skill fails to copy"
new_home copyfail
# shellcheck disable=SC2016 # expands in the stub, not here
printf '#!/bin/sh\nfor last; do :; done\nmkdir -p "$last"\nexit 1\n' >"$tmp/bin/cp" && chmod +x "$tmp/bin/cp"
load "$home"
rm "$tmp/bin/cp"
check "the session is told" grep -q "Could not install skill" "$claude/CLAUDE.md"
load "$home"
check "the next run repairs it" grep -qx -- "- Problems: 0" "$claude/cloud-kit/report.md"

echo "# Skills from other repositories"
new_home outside
other="$tmp/someone/things"
mkdir -p "$other/pack/polish/scripts" "$other/unused"
echo polish >"$other/pack/polish/SKILL.md"
echo script >"$other/pack/polish/scripts/run.sh"
echo root >"$other/SKILL.md"
echo terms >"$other/LICENSE"
mkdir -p "$other/bundle/skills/nested" && echo nested >"$other/bundle/skills/nested/SKILL.md"
echo "bundle terms" >"$other/bundle/LICENSE"
git -C "$other" init -q && git -C "$other" config uploadpack.allowFilter true
git -C "$other" add -A && git -C "$other" -c user.name=t -c user.email=t@example.com commit -qm one
pin="$(git -C "$other" rev-parse HEAD)"
printf '# note\nsomeone/things %s pack/polish\nsomeone/things %s . whole\n' "$pin" "$pin" >"$repo/skills/sources.txt"
printf 'someone/things %s pack/polish\nsomeone/things %s pack/polish prove-it\nsomeone/things %s bundle/skills/nested\n' "$pin" "$pin" "$pin" >"$repo/skills/shelf.txt"
commit sources
load "$home"
check "a skill in a subfolder is installed whole" grep -qx script "$claude/skills/polish/scripts/run.sh"
check "a skill at the root gets the name it was given" grep -qx root "$claude/skills/whole/SKILL.md"
check "git data is not copied" gone "$claude/skills/whole/.git"
check "the repository's license comes along" grep -qx terms "$claude/skills/polish/LICENSE"
check "the nearest license wins" grep -qx "bundle terms" "$claude/cloud-kit/shelf/nested/LICENSE"
check "shelf skills are installed" grep -qx polish "$claude/cloud-kit/shelf/polish/SKILL.md"
check "a shelf skill can share a listed skill's name" grep -q "name: prove-it" "$claude/skills/prove-it/SKILL.md"
check "report lists the shelf" grep -qx -- "- Shelf: polish prove-it nested" "$claude/cloud-kit/report.md"
check "report shows no problems" grep -qx -- "- Problems: 0" "$claude/cloud-kit/report.md"
new_home stall
real_git="$(command -v git)"
# shellcheck disable=SC2016 # expands in the stub, not here
printf '#!/bin/sh\ncase "$*" in *"/sources/"*" fetch "*) [ -e "$HOME/stalled" ] || { touch "$HOME/stalled"; exit 1; } ;; esac\nexec %s "$@"\n' "$real_git" >"$tmp/bin/git" && chmod +x "$tmp/bin/git"
load "$home"
rm "$tmp/bin/git"
hash -r
check "a download that fails once is tried again" [ -e "$home/stalled" -a -f "$claude/skills/polish/SKILL.md" ]
new_home outside
echo two >"$other/pack/polish/SKILL.md" && git -C "$other" -c user.name=t -c user.email=t@example.com commit -qam two
load "$home"
check "a newer upstream version is not picked up" grep -qx polish "$claude/skills/polish/SKILL.md"
mv "$other" "$other.away"
load "$home"
check "the session is told when a source is unreachable" grep -q "Could not install skill polish" "$claude/CLAUDE.md"
check "the copy already installed stays" grep -qx polish "$claude/skills/polish/SKILL.md"
check "the shelf copy stays too" grep -qx polish "$claude/cloud-kit/shelf/polish/SKILL.md"
check "the kit's own skills still install" [ -f "$claude/skills/prove-it/SKILL.md" ]
mv "$other.away" "$other"
load "$home"
check "the next run recovers" grep -qx -- "- Problems: 0" "$claude/cloud-kit/report.md"
: >"$repo/skills/sources.txt" && : >"$repo/skills/shelf.txt" && commit "drop sources"
load "$home"
check "a dropped source is removed" gone "$claude/skills/polish"
check "a dropped shelf skill is removed" gone "$claude/cloud-kit/shelf/polish"

echo "# gstack"
new_home gstack
stack="$tmp/someone/stack"
mkdir -p "$stack/bin"
# shellcheck disable=SC2016 # expands in the stubs, not here
printf '#!/bin/sh\nmkdir -p "$HOME/.gstack"\necho "$2: $3" >>"$HOME/.gstack/config.yaml"\n' >"$stack/bin/gstack-config"
# shellcheck disable=SC2016
printf '#!/bin/sh\ngrep -q "telemetry: off" "$HOME/.gstack/config.yaml" || exit 1\nfor last; do :; done\nmkdir -p "$last/gstack-review"\necho run >>"$HOME/runs"\n' >"$stack/setup"
chmod +x "$stack/setup" "$stack/bin/gstack-config"
git -C "$stack" init -q && git -C "$stack" add -A && git -C "$stack" -c user.name=t -c user.email=t@example.com commit -qm one
stack_pin="$(git -C "$stack" rev-parse HEAD)"
echo "someone/stack $stack_pin" >"$repo/tools/gstack.txt" && commit gstack
KIT_GSTACK=0 load "$home"
check "KIT_GSTACK=0 leaves it out" gone "$claude/cloud-kit/gstack"
check "and that is not a problem" grep -qx -- "- Problems: 0" "$claude/cloud-kit/report.md"
load "$home"
check "it installs, with usage counts off first" grep -qx -- "- gstack: $stack_pin" "$claude/cloud-kit/report.md"
check "its skills stay off the skill list" gone "$claude/skills/gstack-review"
check "its skills are in the kit's folder" [ -d "$claude/cloud-kit/gstack/skills/gstack-review" ]
load "$home"
check "the same version is not built twice" [ "$(wc -l <"$home/runs")" -eq 1 ]
echo "someone/stack ${stack_pin//[0-9]/0}" >"$repo/tools/gstack.txt" && commit "bad pin"
load "$home"
check "the session is told when it fails" grep -q "Could not install gstack" "$claude/CLAUDE.md"
check "the rest still installs" [ -f "$claude/skills/prove-it/SKILL.md" ]
: >"$repo/tools/gstack.txt" && commit "drop gstack"
load "$home"
check "a dropped gstack is removed" gone "$claude/cloud-kit/gstack"

echo "# Pasted above another setup script"
new_home stacked
{ cat "$root/loader.sh" && echo 'echo "the other script ran"'; } >"$tmp/stacked.sh"
HOME="$home" KIT_REPO="file://$repo" bash "$tmp/stacked.sh" >"$tmp/out" 2>&1
check "the kit is installed" grep -qx -- "- Problems: 0" "$claude/cloud-kit/report.md"
check "the other script still runs" grep -qx "the other script ran" "$tmp/out"

echo "# Kit can't be fetched"
new_home offline
printf 'no newline at the end' >"$claude/CLAUDE.md"
check "exits 0" load "$home" "file://$tmp/nowhere"
check "the session is told" grep -q "did not load" "$claude/CLAUDE.md"
load "$home"
check "a later good run replaces the note" lacks "did not load" "$claude/CLAUDE.md"
check "the shared rules arrive" grep -q "Shared working rules" "$claude/CLAUDE.md"
load "$home" "file://$tmp/nowhere"
check "a later failed run keeps the working rules" grep -q "Shared working rules" "$claude/CLAUDE.md"

echo
if [ "$failed" = 0 ]; then echo "All checks passed."; else echo "Some checks failed."; fi
exit "$failed"
