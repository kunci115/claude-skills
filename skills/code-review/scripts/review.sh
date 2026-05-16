#!/usr/bin/env bash
# review.sh — Fetch GitHub PR diff and metadata for Claude to review.
# Usage:
#   bash review.sh <pr-number>                    # current repo
#   bash review.sh <owner/repo>/<pr-number>       # any repo
#   bash review.sh <pr-url>                       # full URL
#   bash review.sh --help

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

show_help() {
  cat <<EOF
Usage: review.sh <pr> [options]

Fetch a GitHub PR for Claude review.

Arguments:
  <pr-number>              PR number in current repo (e.g., 42)
  <owner/repo>/<pr-number> PR in another repo (e.g., kunci115/open-review/5)
  <pr-url>                 Full PR URL

Options:
  --diff-only              Only output the diff (skip metadata)
  --files-only             Only output changed file list
  --help                   Show this help

Examples:
  review.sh 42
  review.sh 42 --diff-only
  review.sh kunci115/open-review/5
  review.sh https://github.com/kunci115/open-review/pull/5
EOF
  exit 0
}

# Parse arguments
[[ "${1:-}" == "--help" ]] && show_help

INPUT="${1:-}"
DIFF_ONLY=false
FILES_ONLY=false

if [[ -z "$INPUT" ]]; then
  echo -e "${RED}Error: PR number or URL required${NC}"
  echo "Usage: review.sh <pr-number>"
  exit 1
fi

shift
for arg in "$@"; do
  case "$arg" in
    --diff-only) DIFF_ONLY=true ;;
    --files-only) FILES_ONLY=true ;;
    --help) show_help ;;
    *) echo -e "${RED}Unknown option: $arg${NC}" ; exit 1 ;;
  esac
done

# Parse input: URL → owner/repo/number
if [[ "$INPUT" =~ ^https?:// ]]; then
  # Extract from URL: https://github.com/owner/repo/pull/42
  if [[ "$INPUT" =~ github\.com/([^/]+)/([^/]+)/pull/([0-9]+) ]]; then
    OWNER="${BASH_REMATCH[1]}"
    REPO="${BASH_REMATCH[2]%.git}"
    PR="${BASH_REMATCH[3]}"
    REPO_FLAG="-R ${OWNER}/${REPO}"
  else
    echo -e "${RED}Error: Could not parse GitHub URL: $INPUT${NC}"
    exit 1
  fi
elif [[ "$INPUT" =~ ^([^/]+)/([^/]+)/([0-9]+)$ ]]; then
  # Format: owner/repo/number
  OWNER="${BASH_REMATCH[1]}"
  REPO="${BASH_REMATCH[2]}"
  PR="${BASH_REMATCH[3]}"
  REPO_FLAG="-R ${OWNER}/${REPO}"
elif [[ "$INPUT" =~ ^[0-9]+$ ]]; then
  # Just a number — use current repo
  PR="$INPUT"
  REPO_FLAG=""
else
  echo -e "${RED}Error: Could not parse input: $INPUT${NC}"
  echo "Expected: PR number, owner/repo/number, or full URL"
  exit 1
fi

# Check gh CLI
if ! command -v gh &>/dev/null; then
  echo -e "${RED}Error: gh CLI not found. Install: https://cli.github.com${NC}"
  exit 1
fi

# Check gh auth silently
if ! gh auth status $REPO_FLAG &>/dev/null 2>&1; then
  echo -e "${RED}Error: gh not authenticated. Run: gh auth login${NC}"
  exit 1
fi

# ─── Fetch PR metadata ───
if ! $FILES_ONLY; then
  echo -e "${CYAN}━━━ PR #${PR} Metadata ━━━${NC}"
  gh pr view "$PR" $REPO_FLAG --json title,body,additions,deletions,files,baseRefName,headRefName,state,author 2>/dev/null | python3 -c "
import json, sys
try:
    d = json.load(sys.stdin)
    print(f'Title: {d[\"title\"]}')
    print(f'Author: {d[\"author\"][\"login\"]}')
    print(f'Branch: {d[\"headRefName\"]} → {d[\"baseRefName\"]}')
    print(f'State: {d[\"state\"]}')
    print(f'Changes: +{d[\"additions\"]} -{d[\"deletions\"]}')
    print(f'Files: {len(d[\"files\"])}')
    print()
    print('Description:')
    if d['body']:
        for line in d['body'].strip().split('\n'):
            print(f'  {line}')
    else:
        print('  (no description)')
    print()
    print('Changed files:')
    for f in sorted(d['files'], key=lambda x: x['path']):
        print(f'  {f[\"path\"]:60s} +{f[\"additions\"]:3d} -{f[\"deletions\"]:3d}')
except Exception as e:
    print(f'Error parsing PR JSON: {e}', file=sys.stderr)
"
  echo ""
fi

# ─── Fetch diff ───
if ! $FILES_ONLY; then
  echo -e "${CYAN}━━━ Diff ━━━${NC}"
  gh pr diff "$PR" $REPO_FLAG 2>/dev/null
fi

# ─── Summary ───
if ! $DIFF_ONLY && ! $FILES_ONLY; then
  LOC=$(gh pr diff "$PR" $REPO_FLAG 2>/dev/null | wc -l)
  echo ""
  echo -e "${GREEN}✓ PR #${PR} ready for review — ${LOC} lines of diff${NC}"
fi
