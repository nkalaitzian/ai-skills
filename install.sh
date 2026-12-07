#!/usr/bin/env bash
# AI Skills installer - installs portable AI skills for any AI coding tool.
#
# Usage:
#   ./install.sh --tool claude
#   ./install.sh --tool codex --skills prelaunch-audit,form-ux
#   ./install.sh --tool cursor --project ~/code/my-site
#   ./install.sh --tool all
#
# Run ./install.sh --list to see every supported tool.
set -euo pipefail

REPO="nkalaitzian/ai-skills"
BRANCH="main"
RAW="https://raw.githubusercontent.com/${REPO}/${BRANCH}"
# skills.manifest is the single source of truth for the skill list: read it
# from the clone when there is one, otherwise from the raw URL.
die() { printf 'error: %s\n' "$1" >&2; exit 1; }

SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

MANIFEST_TEXT=""
if [[ -n "$SCRIPT_DIR" && -f "$SCRIPT_DIR/skills.manifest" ]]; then
  MANIFEST_TEXT="$(cat "$SCRIPT_DIR/skills.manifest")"
else
  MANIFEST_TEXT="$(curl -fsSL --proto '=https' "$RAW/skills.manifest" 2>/dev/null || true)"
  if [[ -z "$MANIFEST_TEXT" ]]; then
    die "could not read skills.manifest (no local copy, and $RAW/skills.manifest is unreachable)"
  fi
fi

# Normalise: drop a UTF-8 BOM and CR from a Windows-edited manifest.
MANIFEST_TEXT="$(printf '%s' "$MANIFEST_TEXT" | tr -d '\357\273\277')"
MANIFEST_TEXT="${MANIFEST_TEXT//$'\r'/}"

manifest_paths() {
  printf '%s\n' "$MANIFEST_TEXT" | sed 's/#.*//' | awk 'NF { print $1 }'
}

# manifest_field <category/skill> <key> : value of key=value on that line
manifest_field() {
  printf '%s\n' "$MANIFEST_TEXT" | sed 's/#.*//' \
    | awk -v p="$1" -v k="$2" '
        NF && $1 == p {
          for (i = 2; i <= NF; i++) {
            if (index($i, k "=") == 1) print substr($i, length(k) + 2)
          }
        }'
}

AVAILABLE="$(manifest_paths | tr '\n' ' ')"
AVAILABLE="${AVAILABLE% }"
[[ -n "$AVAILABLE" ]] || die "skills.manifest lists no skills"

for _p in $AVAILABLE; do
  if [[ ! "$_p" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]]; then
    die "skills.manifest: unexpected entry '$_p' (expected <category>/<skill>)"
  fi
done

DRAFTS=""
for _p in $AVAILABLE; do
  if [[ "$(manifest_field "$_p" status)" == "draft" ]]; then DRAFTS="$DRAFTS $_p"; fi
done

# A manifest entry with no file behind it is a packaging bug, not a surprise
# to discover halfway through an install.
if [[ -n "$SCRIPT_DIR" && -d "$SCRIPT_DIR/skills" ]]; then
  for _p in $AVAILABLE; do
    if [[ ! -f "$SCRIPT_DIR/skills/$_p/SKILL.md" ]]; then
      die "skills.manifest lists $_p but skills/$_p/SKILL.md is missing"
    fi
  done
fi

# Defined before argument parsing so --list can read descriptions.
local_skill_path() {
  local rel="$1"
  if [[ -n "$SCRIPT_DIR" && -f "$SCRIPT_DIR/skills/$rel/SKILL.md" ]]; then
    printf '%s\n' "$SCRIPT_DIR/skills/$rel/SKILL.md"
  fi
  return 0
}

description_of() {
  local d
  d="$(grep -m1 '^description:' "$1" | sed 's/^description:[[:space:]]*//' || true)"
  [[ -n "$d" ]] || d="Portable audit skill."
  printf '%s\n' "$d"
}

TOOL=""
TARGET_DIR=""
PROJECT_DIR="${PWD}"
DRY_RUN=0
SKILL_ARG=""

usage() {
  cat <<'EOF'
AI Skills installer

Install AI skills into the tool you use to build websites, apps, and games.
Ships with launch and security audits, Android release checks, UI/UX patterns,
game design, and a video-to-skill workflow. Skills are grouped by category:
launch, android, ui-ux, game-design, meta.

Usage:
  ./install.sh --tool <tool> [options]
  curl -fsSL https://raw.githubusercontent.com/nkalaitzian/ai-skills/main/install.sh | bash -s -- --tool claude

Tools:
  claude      Claude Code (personal skills)        ~/.claude/skills/<skill>/SKILL.md
  codex       OpenAI Codex CLI (custom prompts)    ~/.codex/prompts/<skill>.md
  gemini      Gemini CLI (custom commands)         ~/.gemini/commands/<skill>.toml
  cursor      Cursor (project rules)               ./.cursor/rules/<skill>.mdc
  windsurf    Windsurf (workflows)                  ./.windsurf/workflows/<skill>.md
  copilot     GitHub Copilot (project instructions) ./.github/instructions/<skill>.instructions.md
  chatgpt     ChatGPT (paste-ready instructions)   ./ai-skills-prompts/<skill>.md
  deepseek    DeepSeek and other chat models       ./ai-skills-prompts/<skill>.md
  generic     Any LLM (system prompt)              ./ai-skills-prompts/<skill>.md
  all         Claude + Codex + Gemini + prompt files

Options:
  --tool, -t <tool>     Target tool (required unless --list).
  --dir, -d <path>      Override the destination directory.
  --project, -p <path>  Project root for Cursor/Windsurf/Copilot and prompts
                        (default: current directory).
  --skills, -s <names>  Comma-separated subset of skills, by name or by
                        category/name (see --list).
  --dry-run             Print what would be written, change nothing.
  --list                List skills and tools.
  --help, -h            Show this help.

After installing: restart the tool (or reload its window) and ask it to
"run a prelaunch audit on this site" or "run a legal and trust audit".
EOF
}

list_all() {
  echo "Skills (category/skill):"
  local rel path desc short req
  for rel in $AVAILABLE; do
    printf '  %s\n' "$rel"
    path="$(local_skill_path "$rel")"
    if [[ -n "$path" ]]; then
      desc="$(description_of "$path")"
      short="${desc:0:150}"
      if [[ ${#desc} -gt 150 ]]; then short="${short%% }..."; fi
      printf '%s\n' "$short" | fold -s -w 86 | sed 's/^/      /'
    else
      echo "      (run from a clone to see descriptions)"
    fi
    req="$(manifest_field "$rel" requires)"
    if [[ -n "$req" ]]; then printf '      requires: %s\n' "${req//,/ }"; fi
  done
  cat <<EOF

Tools:
  claude, codex, gemini, cursor, windsurf, copilot, chatgpt, deepseek,
  generic, all

Examples:
  ./install.sh --tool claude
  ./install.sh --tool codex --skills prelaunch-audit,form-ux
  ./install.sh --tool cursor --project ../my-site
  ./install.sh --tool all --dry-run
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --tool|-t)   TOOL="${2:-}"; shift 2 ;;
    --dir|-d)    TARGET_DIR="${2:-}"; shift 2 ;;
    --project|-p) PROJECT_DIR="${2:-}"; shift 2 ;;
    --skills|-s) SKILL_ARG="${2:-}"; shift 2 ;;
    --dry-run)   DRY_RUN=1; shift ;;
    --list)      list_all; exit 0 ;;
    --help|-h)   usage; exit 0 ;;
    *)           die "unknown option: $1 (try --help)" ;;
  esac
done

[[ -n "$TOOL" ]] || die "missing --tool (try --list)"

# --- source files -----------------------------------------------------------
TMPDIR_DL=""
cleanup() {
  if [[ -n "$TMPDIR_DL" ]]; then
    rm -rf "$TMPDIR_DL"
  fi
  return 0
}
trap cleanup EXIT

fetch_skill() {
  local rel="$1" out="$2"
  curl -fsSL --proto '=https' "$RAW/skills/$rel/SKILL.md" -o "$out" \
    || die "could not download $rel from $RAW (check your network)"
}

# local_skill_path <category/skill> : prints the path when running from a clone.
# (defined above, before argument parsing)

skill_path() {
  local rel="$1" p flat
  p="$(local_skill_path "$rel")"
  if [[ -n "$p" ]]; then
    printf '%s\n' "$p"
    return 0
  fi
  flat="$(printf '%s' "$rel" | tr '/' '_')"
  if [[ -z "$TMPDIR_DL" ]]; then
    TMPDIR_DL="$(mktemp -d)"
    for r in $AVAILABLE; do
      fetch_skill "$r" "$TMPDIR_DL/$(printf '%s' "$r" | tr '/' '_').md"
    done
  fi
  printf '%s\n' "$TMPDIR_DL/$flat.md"
}

# --- helpers ----------------------------------------------------------------
body_of() {
  # Strip a leading YAML frontmatter block, keep everything else.
  awk 'NR==1 && /^---[[:space:]]*$/ {fm=1; next}
       fm==1 && /^---[[:space:]]*$/ {fm=0; next}
       !fm {print}' "$1"
}

toml_escape() { sed 's/\\/\\\\/g; s/"/\\"/g'; }
yaml_quote()  { sed 's/\\/\\\\/g; s/"/\\"/g; s/^/"/; s/$/"/'; }

# write_dest <path> : content on stdin
write_dest() {
  local dest="$1"
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '  would write %s\n' "$dest"
    cat >/dev/null
  else
    mkdir -p "$(dirname "$dest")"
    cat > "$dest"
    printf '  wrote %s\n' "$dest"
  fi
}

# install_skill_dir <dir> : SKILL.md layout used by Claude and Orca
install_skill_dir() {
  local dir="$1" skill src
  for rel in $SELECTED; do
    skill="$(basename "$rel")"
    src="$(skill_path "$rel")"
    if [[ $DRY_RUN -eq 1 ]]; then
      printf '  would copy %s -> %s/%s/SKILL.md\n' "$src" "$dir" "$skill"
    else
      mkdir -p "$dir/$skill"
      cp "$src" "$dir/$skill/SKILL.md"
      printf '  wrote %s/%s/SKILL.md\n' "$dir" "$skill"
    fi
  done
}

# install_codex <dir>
install_codex() {
  local dir="$1" skill src desc
  for rel in $SELECTED; do
    skill="$(basename "$rel")"
    src="$(skill_path "$rel")"
    desc="$(description_of "$src" | yaml_quote)"
    printf -- '---\ndescription: %s\n---\n\n' "$desc" | cat - <(body_of "$src") \
      | write_dest "$dir/$skill.md"
  done
}

# install_gemini <dir>
install_gemini() {
  local dir="$1" skill src desc
  for rel in $SELECTED; do
    skill="$(basename "$rel")"
    src="$(skill_path "$rel")"
    desc="$(description_of "$src" | toml_escape)"
    {
      printf 'description = "%s"\n' "$desc"
      printf 'prompt = %s\n' "'''"
      body_of "$src"
      printf '\n\nUser request (may be empty): {{args}}\n'
      printf '%s\n' "'''"
    } | write_dest "$dir/$skill.toml"
  done
}

# install_project <dir> <extension> <frontmatter...>
install_cursor() {
  local dir="$1" skill src desc
  for rel in $SELECTED; do
    skill="$(basename "$rel")"
    src="$(skill_path "$rel")"
    desc="$(description_of "$src" | yaml_quote)"
    {
      printf -- '---\ndescription: %s\nalwaysApply: false\n---\n\n' "$desc"
      body_of "$src"
    } | write_dest "$dir/$skill.mdc"
  done
}

install_windsurf() {
  # Windsurf workflows: plain markdown, run with /<skill-name>.
  local dir="$1" skill src
  for rel in $SELECTED; do
    skill="$(basename "$rel")"
    src="$(skill_path "$rel")"
    body_of "$src" | write_dest "$dir/$skill.md"
  done
}

install_copilot() {
  local dir="$1" skill src
  for rel in $SELECTED; do
    skill="$(basename "$rel")"
    src="$(skill_path "$rel")"
    {
      printf -- '---\napplyTo: "**"\n---\n\n'
      body_of "$src"
    } | write_dest "$dir/$skill.instructions.md"
  done
}

install_prompts() {
  local dir="$1" label="$2" skill src
  for rel in $SELECTED; do
    skill="$(basename "$rel")"
    src="$(skill_path "$rel")"
    {
      body_of "$src"
      printf '\n\n<!-- Installed for %s from https://github.com/%s -->\n' "$label" "$REPO"
    } | write_dest "$dir/$skill.md"
  done
}

# --- resolve selection ------------------------------------------------------
# Accepts either the plain skill name (form-ux) or the category path
# (ui-ux/form-ux). Drafts are skipped by default, installed when named.
SELECTED=""
for rel in $AVAILABLE; do
  case " $DRAFTS " in
    *" $rel "*) ;;
    *) SELECTED="${SELECTED:+$SELECTED }$rel" ;;
  esac
done
if [[ -n "$SKILL_ARG" ]]; then
  SELECTED=""
  for want in $(printf '%s' "$SKILL_ARG" | tr ',' ' '); do
    match=""
    for rel in $AVAILABLE; do
      if [[ "$rel" == "$want" || "${rel##*/}" == "$want" ]]; then
        match="$rel"
        break
      fi
    done
    [[ -n "$match" ]] || die "unknown skill: $want (choose from: $AVAILABLE)"
    SELECTED="${SELECTED:+$SELECTED }$match"
  done
fi

# --- install ----------------------------------------------------------------
echo "AI skills -> $TOOL"

expand_dir() {
  local p="$1"
  case "$p" in
    "~")   printf '%s\n' "$HOME" ;;
    "~/"*) printf '%s\n' "$HOME/${p#\~/}" ;;
    *)     printf '%s\n' "$p" ;;
  esac
}

case "$TOOL" in
  claude)
    install_skill_dir "$(expand_dir "${TARGET_DIR:-$HOME/.claude/skills}")"
    echo "Done. Restart Claude Code, then run /skills to confirm they are listed."
    ;;
  orca)
    install_skill_dir "$(expand_dir "${TARGET_DIR:-$PWD/skills}")"
    echo "Done. Orca loads skills from skills/<name>/SKILL.md in the bot home."
    ;;
  codex)
    install_codex "$(expand_dir "${TARGET_DIR:-$HOME/.codex/prompts}")"
    echo "Done. In Codex CLI, run /<skill-name> (for example /prelaunch-audit)."
    ;;
  gemini)
    install_gemini "$(expand_dir "${TARGET_DIR:-$HOME/.gemini/commands}")"
    echo "Done. In Gemini CLI, run /<skill-name> (for example /prelaunch-audit)."
    ;;
  cursor)
    install_cursor "$(expand_dir "${TARGET_DIR:-$PROJECT_DIR/.cursor/rules}")"
    echo "Done. Cursor picks the rules up from .cursor/rules; ask it to run the audit."
    ;;
  windsurf)
    install_windsurf "$(expand_dir "${TARGET_DIR:-$PROJECT_DIR/.windsurf/workflows}")"
    echo "Done. In Windsurf, run /<skill-name> (for example /prelaunch-audit)."
    ;;
  copilot)
    install_copilot "$(expand_dir "${TARGET_DIR:-$PROJECT_DIR/.github/instructions}")"
    echo "Done. Copilot loads .github/instructions; ask it to run the audit."
    ;;
  chatgpt|deepseek|generic)
    install_prompts "$(expand_dir "${TARGET_DIR:-$PROJECT_DIR/ai-skills-prompts}")" "$TOOL"
    echo "Done. Open ai-skills-prompts/ and paste a file into the model's instructions or system prompt."
    ;;
  all)
    install_skill_dir "$(expand_dir "${TARGET_DIR:-$HOME/.claude/skills}")"
    install_codex "$(expand_dir "$HOME/.codex/prompts")"
    install_gemini "$(expand_dir "$HOME/.gemini/commands")"
    install_prompts "$(expand_dir "$PROJECT_DIR/ai-skills-prompts")" "all models"
    echo "Done. Claude, Codex, Gemini and paste-ready prompts are installed."
    echo "For Cursor/Windsurf/Copilot, run again with --tool cursor|windsurf|copilot."
    ;;
  *)
    die "unknown tool: $TOOL (try --list)"
    ;;
esac

if [[ $DRY_RUN -eq 1 ]]; then
  echo "(dry run - nothing was written)"
fi
