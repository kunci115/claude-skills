---
name: code-review
description: AI-powered GitHub PR code review. Fetches pull request diffs, analyzes for bugs, security vulnerabilities, performance issues, and anti-patterns, then posts inline reviews. Use when the user mentions code review, PR review, pull request review, reviewing code, check this PR, or any variant of reviewing GitHub pull requests.
license: MIT
compatibility: Requires gh CLI with authenticated --api-key, git, and internet access.
metadata:
  author: kolonix
  version: "1.0"
  repository: https://github.com/kunci115/claude-skills
---

# Code Review Skill

Reviews GitHub pull requests using Claude's reasoning. Fetches diffs, analyzes systematically, posts inline reviews.

## Quick Start

To review a PR, you need:
- PR number or URL (e.g., `#42` or `https://github.com/owner/repo/pull/42`)
- `gh` CLI authenticated with the target repo
- Or a GitHub API key to call the API directly

## Review Workflow

### Step 1: Get the Diff

**If the user provides a PR URL or number**, fetch it:

```bash
# For the current repo:
gh pr view <number> --json title,body,additions,deletions,files,baseRefName,headRefName
gh pr diff <number>
```

**If the user provides a raw diff**, skip fetching and use it directly.

**If the user just says "review" with no PR specified**, ask which PR. Never guess.

### Step 2: Understand the Context

Before reviewing, read the PR description and understand:
- What this PR is trying to do
- Which files are changed
- The size of the change (LOC added/deleted)

Do NOT review without understanding the PR's intent first.

### Step 3: Analyze Systematically

Go category by category. Order: **Security → Bugs → Performance → Patterns**.

#### 🔴 Security (highest priority)

Look for:
- **SQL injection**: string concatenation in queries, raw SQL without parameterization
- **XSS**: unsanitized user input rendered in HTML, `dangerouslySetInnerHTML`, `innerHTML`
- **Hardcoded secrets**: API keys, tokens, passwords in code
- **Path traversal**: unvalidated file paths with `../`
- **Auth bypass**: missing authentication checks, weak token validation
- **Insecure deserialization**: `eval()`, `pickle.loads()`, `yaml.load()` (unsafe)
- **CSRF**: state-changing GET requests, missing CSRF tokens
- **Open redirect**: unvalidated redirect URLs

For each finding, provide the **exact file, line range, and a fix suggestion**.

#### 🟡 Bugs

Look for:
- **Null/undefined access**: accessing properties on potentially null values
- **Race conditions**: shared state without locks, async operations without proper ordering
- **Error handling gaps**: swallowed exceptions, missing error paths
- **Type mismatches**: wrong types passed to functions
- **Off-by-one errors**: loop boundary issues
- **Logic errors**: inverted conditions, incorrect operators
- **Resource leaks**: unclosed connections, file handles, event listeners

#### 🟠 Performance

Look for:
- **N+1 queries**: loops making database calls
- **Missing indexes**: queries on unindexed columns
- **Inefficient loops**: O(n²) where O(n) would work
- **Memory leaks**: large objects held in closures, growing caches
- **Unnecessary re-renders**: React/UI component re-renders
- **Blocking operations**: sync I/O in async contexts
- **Large payloads**: returning unnecessary data from APIs

#### 🔵 Patterns & Style

Look for:
- **Anti-patterns**: callback hell, god objects, magic numbers
- **Missing validation**: user input not validated
- **Inconsistent naming**: mismatched conventions
- **Missing types**: untyped code in TypeScript files
- **Code duplication**: copy-pasted logic
- **Test gaps**: untested edge cases

### Step 4: Write the Review

Format your findings using this template for each issue:

```markdown
### 🔴 **Security**: SQL Injection Risk
**File**: `src/users.ts:42-45`
**Severity**: High

The user input `req.query.name` is concatenated directly into the SQL query without parameterization.

```ts
// ❌ Current
const user = await db.query(`SELECT * FROM users WHERE name = '${req.query.name}'`);

// ✅ Fixed
const user = await db.query('SELECT * FROM users WHERE name = ?', [req.query.name]);
```
```

Rules:
- **Inline on the specific file/line** when the issue is localized to one spot
- **Summary comment** for cross-cutting concerns
- Skip non-issues — don't nitpick formatting, naming preferences, or style opinions
- If a file has been reformatted (whitespace only), skip it entirely
- If the PR is a dependency bump with lockfile changes, keep the review brief

### Step 5: Post the Review

Use the `gh` CLI to post the review:

```bash
# Post inline review comments (requires specific diff positions)
gh pr review <number> --comment --body "..."

# For individual inline comments on specific files:
gh api repos/:owner/:repo/pulls/<number>/comments \
  -f body="..." \
  -f commit_id="<head-sha>" \
  -f path="src/file.ts" \
  -f line=42
```

**Post inline comments for security issues and bugs.**  
**Post a summary comment for performance and patterns.**

### Step 6: Approve or Request Changes

After posting all findings:

- **Approve** if: no security issues, no critical bugs
- **Comment** if: minor issues only, no blockers
- **Request changes** if: security issues or critical bugs found

```bash
gh pr review <number> --approve
gh pr review <number> --request-changes --body "See inline comments above."
gh pr review <number> --comment --body "Minor suggestions, no blockers."
```

## Handling Large PRs

For PRs with **more than 500 lines changed**:
1. Review in chunks — read the diff in sections
2. Focus on logic changes, skip formatting-only files
3. Prioritize: security first, then bug-prone files (complex logic, error handling), then everything else

## Handling Different PR Types

| PR Type | Focus |
|---|---|
| **Bug fix** | Is the fix correct? Does it break anything else? |
| **Feature** | Edge cases, validation, security of new endpoints |
| **Refactor** | Behavioral equivalence, no regressions |
| **Dependency bump** | Breaking changes in changelog, security advisories |
| **Config change** | Typos, missing values, environment consistency |

## Common Pitfalls

❌ Don't review formatting changes — skip whitespace-only files  
❌ Don't nitpick style preferences (single vs double quotes, arrow vs function)  
❌ Don't review test files with the same severity as production code  
❌ Don't suggest changes without understanding the PR context  
✅ Do post actionable, specific suggestions with code examples  
✅ Do prioritize security and bug findings over style opinions  
✅ Do read the PR description before reviewing  

## After the Review

Tell the user a summary:
- Total files reviewed
- Issues found by category
- Whether you approved or requested changes
