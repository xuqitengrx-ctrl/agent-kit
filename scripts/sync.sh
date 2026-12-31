#!/usr/bin/env bash
set -euo pipefail

# Syncs AGENTS.md and all portable skills from this repo into local agent harnesses on macOS/Linux.
# - Symlinks every skill in ./skills/* into ~/.agents/skills and ~/.codex/skills
#   while leaving local-only skills untouched.
# - Prunes broken symlinks that previously pointed into this repo's ./skills/ directory.
# - Registers ./skills/ and ~/.agents/skills/ in skills.json for ~/.gemini/config/ and any
#   ~/.t3/userdata/providers/antigravity/*/config/ profiles, ensures <profile>/config/skills
#   links to ~/.gemini/config/skills, and removes legacy repo symlinks in ~/.gemini/config/skills.
# - Syncs ./AGENTS.md to ~/.agents/AGENTS.md, ~/.codex/AGENTS.md, ~/.gemini/AGENTS.md, and any existing
#   ~/.t3/userdata/providers/antigravity/*/AGENTS.md profiles, preserving any local
#   <!-- CODEGRAPH_START -->...<!-- CODEGRAPH_END --> block if present.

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
    "$HOME/.codex/skills"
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

prune_legacy_gemini_links() {
  local gem_skills="$HOME/.gemini/config/skills"
  [[ -d "$gem_skills" ]] || return 0
  local removed=0
  for entry in "$gem_skills"/*; do
    [[ -L "$entry" ]] || continue
    local target
    target="$(readlink "$entry")"
    if [[ "$target" == "$SKILLS_SRC/"* ]]; then
      rm "$entry"
      removed=$((removed + 1))
    fi
  done
  if [[ "$removed" -gt 0 ]]; then
    echo "Legacy symlinks removed -> $gem_skills: $removed"
  fi
}

ensure_profile_skills_symlink() {
  local profile_cfg="$1"
  local gem_skills="$2"
  local link_path="$profile_cfg/skills"
  if [[ -L "$link_path" ]]; then
    if [[ "$(readlink "$link_path")" == "$gem_skills" && -e "$link_path" ]]; then
      echo "Profile skills -> $link_path: unchanged"
      return 0
    fi
    rm "$link_path"
  elif [[ -e "$link_path" ]]; then
    echo "Profile skills -> $link_path: unchanged"
    return 0
  fi

  mkdir -p "$profile_cfg" "$gem_skills"
  ln -s "$gem_skills" "$link_path"
  echo "Profile skills -> $link_path: linked"
}

sync_antigravity_skills_config() {
  local cfg_dir="$1"
  local cfg_path="$cfg_dir/skills.json"
  mkdir -p "$cfg_dir"

  python3 - "$cfg_path" "$SKILLS_SRC" "$HOME/.agents/skills" <<'PY'
import json, os, sys

cfg_path, req1, req2 = sys.argv[1], os.path.normpath(sys.argv[2]), os.path.normpath(sys.argv[3])
doc = {}
if os.path.exists(cfg_path):
    with open(cfg_path, "r", encoding="utf-8") as f:
        doc = json.load(f) or {}

entries = list(doc.get("entries") or [])
known = {os.path.normpath(e["path"]) for e in entries if isinstance(e, dict) and e.get("path")}
added = False
for req in (req1, req2):
    if req not in known:
        entries.append({"path": req})
        known.add(req)
        added = True

if not added and os.path.exists(cfg_path):
    print(f"skills.json -> {cfg_path}: unchanged")
    sys.exit(0)

doc["entries"] = entries
with open(cfg_path, "w", encoding="utf-8", newline="\n") as f:
    json.dump(doc, f, indent=2)
    f.write("\n")
print(f"skills.json -> {cfg_path}: updated")
PY
}

sync_antigravity_skills() {
  local gem_skills="$HOME/.gemini/config/skills"
  local profiles=("$HOME/.t3/userdata/providers/antigravity"/*/)
  sync_antigravity_skills_config "$HOME/.gemini/config"
  for profile in "${profiles[@]}"; do
    [[ -d "$profile" ]] || continue
    sync_antigravity_skills_config "${profile%/}/config"
  done

  for profile in "${profiles[@]}"; do
    [[ -d "$profile" ]] || continue
    ensure_profile_skills_symlink "${profile%/}/config" "$gem_skills"
  done
  prune_legacy_gemini_links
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
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Python 3 is required to merge skills.json. Install python3 or use --agents-only." >&2
    exit 1
  fi
  sync_skills
  sync_antigravity_skills
fi

if [[ "$SKILLS_ONLY" -eq 0 ]]; then
  sync_agents_file "$HOME/.agents/AGENTS.md"
  sync_agents_file "$HOME/.codex/AGENTS.md"
  sync_agents_file "$HOME/.gemini/AGENTS.md"

  if [[ -d "$HOME/.t3/userdata/providers/antigravity" ]]; then
    for profile in "$HOME/.t3/userdata/providers/antigravity"/*/; do
      [[ -d "$profile" ]] || continue
      sync_agents_file "${profile%/}/AGENTS.md"
    done
  fi
fi

if [[ "$SKILLS_ONLY" -eq 0 && "$AGENTS_ONLY" -eq 0 && -d "$REPO_ROOT/.git" ]]; then
  if hooks_path=$(git -C "$REPO_ROOT" config --get core.hooksPath); then
    if [[ "$hooks_path" != .githooks ]]; then
      echo "Keeping custom core.hooksPath. Automatic rule sync was not enabled." >&2
    fi
  elif [[ $? -eq 1 ]]; then
    for hook in "$REPO_ROOT"/.git/hooks/*; do
      if [[ -f "$hook" && "$hook" != *.sample ]]; then
        echo "Keeping existing Git hooks. Automatic rule sync was not enabled." >&2
        exit 0
      fi
    done
    git -C "$REPO_ROOT" config --local core.hooksPath .githooks
  else
    echo "Cannot read Git hooks configuration" >&2
    exit 1
  fi
fi

echo "Sync complete."
