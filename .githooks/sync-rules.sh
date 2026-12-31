#!/bin/sh
set -eu

# A rebase may create intermediate commits before post-rewrite sees the final tree.
if [ "${1##*/}" = post-commit ] && [ -d "$(git rev-parse --git-path rebase-merge)" ]; then
  exit 0
fi

if ! git diff --quiet HEAD -- AGENTS.md; then
  echo "agent-kit: skipping sync because AGENTS.md has local changes." >&2
  exit 0
fi

exec bash scripts/sync.sh --agents-only </dev/null
