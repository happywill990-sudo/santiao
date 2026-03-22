#!/usr/bin/env bash
set -euo pipefail

red() { printf '\033[31m%s\033[0m\n' "$*"; }
yellow() { printf '\033[33m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }
blue() { printf '\033[36m%s\033[0m\n' "$*"; }

fail=0
warn=0

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  red "Not inside a git repository."
  exit 2
fi

repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"

blue "== pre-push check =="
blue "repo: $repo_root"

staged_names=$(git diff --cached --name-only)

if [[ -z "$staged_names" ]]; then
  yellow "No staged changes. Nothing to check."
  exit 0
fi

blue "\n== staged files =="
printf '%s\n' "$staged_names"

# 1) blocked file/path patterns
blocked_paths_regex='(^|/)(TOOLS\.md|\.env($|\.)|\.openclaw/|\.clawhub/|logs/|memory/.*\.(json|txt|log|sh)$)|(^|/).+\.(log|tar\.gz|pem|key|p12|pfx)$'
blocked_hits=$(printf '%s\n' "$staged_names" | grep -E "$blocked_paths_regex" || true)
if [[ -n "$blocked_hits" ]]; then
  red "\n[FAIL] blocked/sensitive file patterns detected in staged changes:"
  printf '%s\n' "$blocked_hits"
  fail=1
fi

# 2) suspicious secrets in staged diff
secret_regex='(token|secret|api[_-]?key|password|authorization:|bearer |cookie:|session=|x-api-key|appsecret|gateway\.auth|sk-[A-Za-z0-9_-]{10,}|AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|glpat-[A-Za-z0-9_-]{20,})'
secret_hits=$(git diff --cached --unified=0 | grep -Ein "$secret_regex" || true)
if [[ -n "$secret_hits" ]]; then
  red "\n[FAIL] suspicious secret-like content found in staged diff:"
  printf '%s\n' "$secret_hits"
  fail=1
fi

# 3) common runtime garbage warnings
runtime_warn_regex='(^|/)(tmp/|temp/|cache/|dist/|build/|coverage/|node_modules/|__pycache__/)|\.tmp$|\.swp$'
runtime_warn_hits=$(printf '%s\n' "$staged_names" | grep -E "$runtime_warn_regex" || true)
if [[ -n "$runtime_warn_hits" ]]; then
  yellow "\n[WARN] runtime/generated files detected:"
  printf '%s\n' "$runtime_warn_hits"
  warn=1
fi

# 4) remind about memory markdown review
memory_hits=$(printf '%s\n' "$staged_names" | grep -E '^memory/.*\.md$' || true)
if [[ -n "$memory_hits" ]]; then
  yellow "\n[WARN] memory markdown files are staged; confirm they contain no temporary secrets/codes:"
  printf '%s\n' "$memory_hits"
  warn=1
fi

# 5) summary views
blue "\n== staged summary =="
git diff --cached --stat

if [[ "$fail" -ne 0 ]]; then
  red "\nPre-push check FAILED. Fix the issues above before push."
  yellow "Useful commands:"
  printf '%s\n' \
    '  git restore --staged <file>' \
    '  git diff --cached' \
    '  git status --short --ignored'
  exit 1
fi

if [[ "$warn" -ne 0 ]]; then
  yellow "\nPre-push check passed with warnings. Review before pushing."
else
  green "\nPre-push check passed."
fi
