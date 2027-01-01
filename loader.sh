#!/bin/bash
# claude-cloud-kit loader. Paste this whole file into a cloud environment's Setup script, above anything already there.
# It fetches the kit, runs install.sh and never stops a session from starting. To pin an environment, set KIT_REF to a tag. To test a change, set it to a branch.
# Public repositories: this kit first, then where its skills come from, each at a fixed commit:
#     https://github.com/praxstack/claude-cloud-kit
#     https://github.com/abdiraimov-otabek/dashboard-design-skill
#     https://github.com/addyosmani/agent-skills
#     https://github.com/addyosmani/web-quality-skills
#     https://github.com/agshinrajabov/no-slop-design
#     https://github.com/anthropics/skills
#     https://github.com/appllama/appllama-skills
#     https://github.com/caylent/tufte-data-viz
#     https://github.com/cathrynlavery/diagram-design
#     https://github.com/CloudAI-X/threejs-skills
#     https://github.com/Dionisselami/thinkui-anti-slop
#     https://github.com/emilkowalski/skills
#     https://github.com/enesozturk/dimensional-drawing
#     https://github.com/flohoeller/affectui
#     https://github.com/greensock/gsap-skills
#     https://github.com/hamelsmu/evals-skills
#     https://github.com/heydamir/unslop
#     https://github.com/heygen-com/hyperframes
#     https://github.com/ibelick/skills
#     https://github.com/Jakubantalik/transitions.dev
#     https://github.com/jakubkrehel/skills
#     https://github.com/janestreet/agent_skills
#     https://github.com/juliobsz/skills
#     https://github.com/kaankiziltug/logo-design-skill
#     https://github.com/Leonxlnx/taste-skill-classics
#     https://github.com/LeoStehlik/no-slop-ui
#     https://github.com/LottieFiles/motion-design-skill
#     https://github.com/nextlevelbuilder/ui-ux-pro-max-skill
#     https://github.com/Nutlope/hallmark
#     https://github.com/pbakaus/impeccable
#     https://github.com/poteto/brainmaxxing
#     https://github.com/prathameshagrawal/design-anti-slop
#     https://github.com/praxstack/aihero-mattpocock-skills (from https://github.com/mattpocock/skills )
#     https://github.com/praxstack/cursor-plugins (from https://github.com/cursor/plugins )
#     https://github.com/praxstack/garrytan-gstack (from https://github.com/garrytan/gstack )
#     https://github.com/praxstack/obra-superpowers (from https://github.com/obra/superpowers )
#     https://github.com/praxstack/tstack-generic (from https://github.com/t3dotgg/tstack )
#     https://github.com/shadcn-ui/ui
#     https://github.com/shadcn/improve
#     https://github.com/trailofbits/skills
#     https://github.com/tw93/kami
#     https://github.com/vercel-labs/agent-browser
#     https://github.com/vercel-labs/agent-skills
#     https://github.com/wondelai/skills
#   Other sources, listed for reference and not installed:
#     https://github.com/praxstack/skills-and-personas (keeps the skill packs up to date)
#     https://github.com/praxstack/ledger-atlas (scripts/cloud-skill-setup.sh, installs many of these)
#     https://github.com/vercel-labs/skills
#     https://github.com/VoltAgent/awesome-design-md (style guides of 134 known brands, read on demand)
#     https://github.com/ostaver/Sharp-design (ready-made page styles, read on demand)
#     https://github.com/ZenithFr/web-element-repositories (a list of free design sites, read on demand)
#     https://github.com/Fission-AI/OpenSpec and https://github.com/github/spec-kit
#     https://github.com/Graphify-Labs/graphify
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
