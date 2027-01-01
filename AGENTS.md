# Agent Onboarding

Power of Families WordPress site. PHP 8.4 / TypeScript / Docker.

## Worktree setup

In a `git worktree` (under `.claude/worktrees/`), default to **Pattern A** (its own DB
copy, streamed from main's dump) from
[README → Sharing DB / WordPress data](README.md#sharing-db--wordpress-data-with-the-main-checkout).
Follow the README steps, including the one-time theme bootstrap: a fresh worktree has
neither the theme's `vendor/` nor its `dist/`.

- **B** (main's running `db` container): site writes from the worktree mutate main's data.
- **C** (symlinked `db-data`): never run two `db` containers against it; that can corrupt
  the data.

## Key Facts

- Theme JS/CSS is built via `@wordpress/scripts` (webpack) into `wp-content/themes/power-of-families/dist/`. Never edit files in `dist/` directly.
- Indentation: spaces in PHP; tabs in TS and CSS, which Prettier enforces
  (`npm run format:check`).
- Deploy: push to `main` triggers rsync of the theme directory to production via `.github/workflows/deploy.yml`.
- After a plugin, theme or core update, smoke-test the site with `npm run smoke` (one-time
  setup: `npm run smoke:install`).
- The PHPUnit suite carries no `@group` annotations, so a `--group` filter selects nothing
  and fails. Add the annotations before adding a group filter.

## Copilot review

Make sure every GitHub Copilot review comment on the PR has either been
addressed or been found unnecessary. Never merge with Copilot feedback left
unexamined — decide on each comment, and say which ones you're dismissing and
why.

- Read both the inline comments and the full review body. The body carries _suppressed
  comments_ that never appear in the inline API, and they can be valid.
- Copilot does **not** re-review when you push fixes, so "no new comments" after a push
  means nobody looked again, not that the fix was approved. Ask before merging if you want
  another look.

Commands and API traps: `docs/agents/copilot-review.md`. Read it before checking or
requesting a review.

## Agent skills

### Issue tracker

GitHub Issues on `jloosli/power-of-families`, via the `gh` CLI. See `docs/agents/issue-tracker.md`.

**The tracker is the backlog — nothing else is.** Start with `gh issue list`. Documents under
`docs/architecture/` are dated analysis snapshots, not work queues; where one disagrees with
an issue, the issue is right. The 2026-08-12 deepening review carries a table mapping its
candidates to their issues, kept there because it goes stale as they close.

### Triage labels

Default canonical vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context layout — `CONTEXT.md` + `docs/adr/` at the repo root (neither created yet; producer skills will create them lazily). See `docs/agents/domain.md`.
