# 🧠 Kolonix Skills for Claude Code

Open-source skill marketplace for Claude Code. Install in one command.

## Available Skills

### 🔍 code-review

AI-powered PR code review. Zero server, zero config — Claude reads your PR diff and posts inline reviews.

| Category | Checks |
|---|---|
| 🔴 Security | SQL injection, XSS, hardcoded secrets, auth bypass |
| 🟡 Bugs | Null refs, race conditions, error handling, logic errors |
| 🟠 Performance | N+1 queries, memory leaks, blocking ops |
| 🔵 Patterns | Anti-patterns, validation gaps, code duplication |

**Why this over CodeRabbit / Qodo Merge?**
- No SaaS dependency — runs in Claude Code
- No server to maintain
- Uses Claude's native reasoning, not a separate LLM call
- MIT licensed, customizable

## Install

```bash
# In Claude Code:
/plugin marketplace add kunci115/claude-skills
/plugin install code-review
```

## Usage

```bash
# Review a PR in current repo
Review PR #42

# Review any repo
Review https://github.com/owner/repo/pull/42

# With helper script
bash skills/code-review/scripts/review.sh 42
```

## How It Works

```
User: "review PR #42"
  → Claude fetches diff via gh CLI
  → Analyzes systematically (security → bugs → perf → patterns)
  → Posts inline review comments on GitHub
  → Approves or requests changes
```

## Requirements

- Claude Code with plugin support
- `gh` CLI authenticated
- Git

---

Built by [Rino](https://github.com/kunci115) · [Sponsor](https://github.com/sponsors/kunci115) · MIT
