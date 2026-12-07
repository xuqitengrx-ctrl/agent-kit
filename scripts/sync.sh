#!/usr/bin/env bash
set -euo pipefail

# Syncs AGENTS.md and all portable skills from this repo into local agent harnesses on macOS/Linux.
# - Symlinks every skill in ./skills/* into ~/.agents/skills, ~/.claude/skills, ~/.codex/skills,
#   and ~/.gemini/config/skills while leaving local-only skills untouched.
# - Prunes broken symlinks that previously pointed into this repo's ./skills/ directory.
# - Syncs ./AGENTS.md to ~/.codex/AGENTS.md, ~/.gemini/AGENTS.md, and any existing
#   ~/.t3/userdata/providers/antigravity/*/AGENTS.md profiles, preserving any local
#   <!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END --> block if present.
# - Leaves ~/.claude/CLAUDE.md untouched.

SKILLS_ONLY=0
AGENTS_ONLY=0
for arg in "$@"; do
  case "$arg" in
    --skills-only) SKILLS_ONLY=1 ;;
    --agents-only) AGENTS_ONLY=1 ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Usage: $0 [--skills-only | --agents-only]" >&2
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SKILLS_SRC="$REPO_ROOT/skills"
AGENTS_SRC="$REPO_ROOT/AGENTS.md"

[[ -d "$SKILLS_SRC" ]] || { echo "Missing skills directory: $SKILLS_SRC" >&2; exit 1; }
[[ -f "$AGENTS_SRC" ]] || { echo "Missing AGENTS.md: $AGENTS_SRC" >&2; exit 1; }

sync_skills() {
  local roots=(
    "$HOME/.agents/skills"
    "$HOME/.claude/skills"
    "$HOME/.codex/skills"
    "$HOME/.gemini/config/skills"
  )

  local total=0
  for d in "$SKILLS_SRC"/*/; do
    [[ -f "${d}SKILL.md" ]] && total=$((total + 1))
  done

  for root in "${roots[@]}"; do
    mkdir -p "$root"
    local linked=0 unchanged=0 pruned=0

    for src in "$SKILLS_SRC"/*/; do
      [[ -f "${src}SKILL.md" ]] || continue
      local target="${src%/}"
      local name
      name="$(basename "$target")"
      local dest="$root/$name"

      if [[ "$dest" == "$target" ]]; then
        continue
      fi

      if [[ -L "$dest" ]]; then
        local current
        current="$(readlink "$dest")"
        if [[ "$current" == "$target" ]]; then
          unchanged=$((unchanged + 1))
          continue
        fi
        rm "$dest"
      elif [[ -e "$dest" ]]; then
        rm -rf "$dest"
      fi

      ln -s "$target" "$dest"
      linked=$((linked + 1))
    done

    # Prune dead symlinks that previously pointed into this repo's skills/ dir
    for entry in "$root"/*; do
      [[ -L "$entry" ]] || continue
      local target
      target="$(readlink "$entry")"
      if [[ "$target" == "$SKILLS_SRC/"* && ! -e "$target" ]]; then
        rm "$entry"
        pruned=$((pruned + 1))
      fi
    done

    echo "Skills -> $root: $linked linked, $unchanged unchanged, $pruned pruned (total repo skills: $total)"
  done
}

sync_agents_file() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"

  local tmp
  tmp="$(mktemp)"
  trap 'rm -f "$tmp"' RETURN

  if [[ -f "$dest" ]] && grep -q 'CODEGRAPH_START' "$dest" && grep -q 'CODEGRAPH_END' "$dest"; then
    awk '
      /<!-- *CODEGRAPH_START *-->/ { keep=1 }
      keep { print }
      /<!-- *CODEGRAPH_END *-->/ { keep=0 }
    ' "$dest" > "$tmp"
    printf '\n' >> "$tmp"
    cat "$AGENTS_SRC" >> "$tmp"
  else
    cp "$AGENTS_SRC" "$tmp"
  fi

  if [[ -f "$dest" ]] && cmp -s "$tmp" "$dest"; then
    echo "AGENTS.md -> $dest: unchanged"
  else
    cp "$tmp" "$dest"
    echo "AGENTS.md -> $dest: updated"
  fi
}

if [[ "$AGENTS_ONLY" -eq 0 ]]; then
  sync_skills
fi

if [[ "$SKILLS_ONLY" -eq 0 ]]; then
  sync_agents_file "$HOME/.codex/AGENTS.md"
  sync_agents_file "$HOME/.gemini/AGENTS.md"

  if [[ -d "$HOME/.t3/userdata/providers/antigravity" ]]; then
    for profile in "$HOME/.t3/userdata/providers/antigravity"/*/; do
      [[ -d "$profile" ]] || continue
      sync_agents_file "${profile%/}/AGENTS.md"
    done
  fi
fi

echo "Sync complete."
