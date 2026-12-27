#!/bin/bash
# claude-cloud-kit loader. Paste this whole file into a cloud environment's Setup script.
# It fetches the kit and runs install.sh. It never stops a session from starting.
# If the environment already has a setup script, paste this above it. Both will run.
# To pin an environment, set KIT_REF to a tag. To test a change, set it to a branch.
#
# Public repositories
#   This kit, the only one the loader fetches:
#     https://github.com/praxstack/claude-cloud-kit
#   Other skill and tool sources, listed for reference and not installed:
#     https://github.com/praxstack/skills-and-personas
#     https://github.com/praxstack/cursor-plugins (pstack)
#     https://github.com/praxstack/ledger-atlas (scripts/cloud-skill-setup.sh, installs many of these)
#     https://github.com/garrytan/gstack
#     https://github.com/t3dotgg/tstack
#     https://github.com/obra/superpowers
#     https://github.com/mattpocock/skills
#     https://github.com/anthropics/skills
#     https://github.com/vercel-labs/skills
#     https://github.com/Fission-AI/OpenSpec
#     https://github.com/github/spec-kit
#     https://github.com/Graphify-Labs/graphify
#     https://github.com/heygen-com/hyperframes
#     https://github.com/uizze/uizze
#     https://github.com/upstash/context7
#     https://github.com/microsoft/playwright-cli

(
KIT_REPO="${KIT_REPO:-https://github.com/praxstack/claude-cloud-kit}"
KIT_REF="${KIT_REF:-main}"

export GIT_TERMINAL_PROMPT=0
claude="${HOME:-/root}/.claude"
kit="$claude/cloud-kit"
mkdir -p "$kit"

fetch() {
  rm -rf "$kit/src.new"
  timeout -k 5 30 git clone -q --depth 1 --branch "$KIT_REF" "$KIT_REPO" "$kit/src.new" &&
    [ -f "$kit/src.new/install.sh" ]
}

fetched=no
for pause in 0 2 5; do
  sleep "$pause"
  if fetch; then fetched=yes; break; fi
done

if [ "$fetched" = yes ]; then
  rm -rf "$kit/src" && mv "$kit/src.new" "$kit/src"
  timeout -k 5 150 bash "$kit/src/install.sh" || echo "[cloud-kit] finished with problems, see $kit/report.md"
else
  rm -rf "$kit/src.new"
  echo "[cloud-kit] could not fetch $KIT_REPO ($KIT_REF)"
  # Tell the session, unless an earlier copy of the rules is already in place.
  if ! grep -qs 'cloud-kit:start' "$claude/CLAUDE.md"; then
    cat >>"$claude/CLAUDE.md" <<NOTE

<!-- cloud-kit:start -->
The shared rules and skills did not load: setup could not fetch $KIT_REPO ($KIT_REF).
Tell the user once. To load them in this session, run:
\`rm -rf $kit/src && git clone --depth 1 --branch $KIT_REF $KIT_REPO $kit/src && bash $kit/src/install.sh\`
<!-- cloud-kit:end -->
NOTE
  fi
fi
exit 0
)
