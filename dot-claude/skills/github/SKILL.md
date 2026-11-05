---
name: github
description: >
  Load this skill when using the `gh` CLI for GitHub work: reading repo files without
  cloning, checking out PRs into worktrees, working with PR stacks
  Examples of when to load this skill:
  - "break this PR into a stack"
  - "use gh stack to submit these branches"
  - "read this file from the repo without cloning it"
  - "check out this PR into a worktree"
  - "search issues semantically"
  - "reply to that review comment" / "leave a comment on the PR"
---

# GitHub CLI (`gh`)

Covers `gh` behavior not reliably in pretraining: the `gh-stack` extension
(unknown entirely) and `gh` features added in recent releases. For everything
else, use existing knowledge or `gh <command> --help`.

## `gh api`

`gh api` is read-only here. Never use it for anything with a side effect —
editing, commenting, creating, merging, closing, labeling — a dedicated
subcommand exists for that (`gh pr comment`, `gh pr review`, `gh pr edit`,
`gh issue comment`, `gh issue edit`, etc.); use it instead. Reserve `gh api`
for reads that have no subcommand equivalent (custom field selection,
GraphQL-only data).

Exceptions (no `gh` subcommand covers these):

- Replying to a specific PR review comment thread: `gh api
  repos/{owner}/{repo}/pulls/{pull_number}/comments/{comment_id}/replies -f
  body='...'`, or install the `agynio/gh-pr-review` extension
  (`gh pr-review comments reply <pr-number> -R owner/repo --thread_id
  <thread-id> --body <message>`).
- Editing an existing comment by ID: `gh pr comment`/`gh issue comment` only
  support `--edit-last`, not an arbitrary comment. Use `gh api
  repos/{owner}/{repo}/issues/comments/{comment_id} -X PATCH -f body='...'`
  for an issue/PR-level comment, or `gh api
  repos/{owner}/{repo}/pulls/comments/{comment_id} -X PATCH -f body='...'`
  for a review (inline) comment.

## PR comment footer

Every PR comment, review body, and review-thread reply posted or edited
(`gh pr comment`, `gh pr review --body`, `gh api .../replies`, `gh api ...
-X PATCH`) must end with this footer, separated from the body by a blank line:

```markdown
---
<sub>🤖 Written by DW's clanker</sub>
```

When editing a comment that already has the footer, don't add a second one.

## Stacked PRs (gh-stack)

`gh stack` manages an ordered chain of branches, each with its own PR based on
the branch below it. Non-interactive use is the load-bearing rule: `gh stack`
detects whether stdout is a TTY, and the wrong invocation blocks forever under
an agent harness or a piped shell.

| Always run | Never run bare |
|---|---|
| `gh stack view --json` | `gh stack view` (opens a TUI) |
| `gh stack submit --auto` | `gh stack submit` (prompts per PR) |
| `gh stack merge <target> --yes` | `gh pr merge` (can't merge a stack) |
| `gh stack init <branch>...` | `gh stack init` (prompts for names) |
| `gh stack checkout <target>` | `gh stack checkout` (opens a menu) |
| `gh stack up/down/top/bottom` | `gh stack switch` / `gh stack modify` (menu/TUI only) |

Before creating a stack, before restructuring one, when a command fails, or on
a rebase/merge conflict, read `references/gh-stack/gh-stack.md` — it covers
setup, branch placement, the core loop, syncing, merge scoping, the
`view --json` schema, and exit-code recovery. It in turn points to
`references/gh-stack/references/{stack-design,commands,troubleshooting}.md`
for deeper detail on each of those topics; load only the one that matches the
task.

## Newer `gh` core commands/flags

```bash
gh repo read-file <path> --repo OWNER/REPO [--ref REF] [-o output-path]
gh repo read-dir [<path>] --repo OWNER/REPO [--ref REF]
# preview; support --json/--jq/--template
# read-file blocks terminal escape sequences unless --allow-escape-sequences; --output writes raw bytes

gh pr checkout <number> --worktree /path/to/wt --branch local-branch-name

gh issue create --type Bug --parent 100 --blocked-by 200,201 --blocking 300
# --type sets issue type, --parent makes it a sub-issue, --blocked-by/--blocking set dependency links

gh search issues "query" --search-type semantic   # or hybrid (keyword+semantic)
# default --search-type is lexical; semantic/hybrid: relevance-ranked only (no --sort/--order),
# single page, issues only, unavailable on GHES

gh discussion list --repo OWNER/REPO   # preview
gh discussion create --category "General" --title "Hello" --body "Hello World!"
gh discussion view 123
gh discussion comment 123
```

- `gh extension install` no longer requires authentication.
- `gh extension uninstall` is now an alias for `gh extension remove`.
- `gh release download` works on public repos without authentication.
