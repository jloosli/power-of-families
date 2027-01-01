# Copilot review

How to read and request GitHub Copilot reviews on this repo. The rule for when a PR may
merge is in `AGENTS.md`.

## Reading the feedback

```sh
gh pr view <n> --json reviews --jq '.reviews[] | "\(.author.login) [\(.state)]: \(.body)"'
gh api --paginate repos/jloosli/power-of-families/pulls/<n>/comments \
    --jq '.[] | "\(.user.login) @ \(.path):\(.line)\n\(.body)"'
```

Feedback arrives in two places and you have to read both:

- **Inline comments** (the second command) — the line-anchored findings. Keep
  `--paginate`; without it `gh api` returns only the first 30, so a busy PR
  would silently truncate and you'd think you'd seen everything.
- **The review body** (the first command) — besides the summary, this carries
  _suppressed comments_: lower-confidence findings Copilot withholds from the
  inline API. They sit in a `<summary>Suppressed comments (N)</summary>` block
  and never appear in `pulls/<n>/comments`, so an empty result from that
  endpoint does **not** mean there was no feedback. They can be perfectly
  valid — both real issues Copilot caught on #63 arrived this way, and
  following the inline API alone would have merged them unexamined. Print the
  body in full rather than truncating it.

Copilot skips generated files, so a lockfile-only PR gets "Copilot wasn't able
to review any files in this pull request" — nothing to action there.

## Asking for another review

Copilot reviews the commit it was triggered on and does **not** re-review when
you push fixes. If you want it to look again, ask explicitly:

```sh
gh pr edit <n> --add-reviewer "@copilot"
```

The `@copilot` reviewer alias needs a reasonably recent `gh` (verified on
2.97.0); if your version rejects it, upgrade rather than assuming Copilot
review is unavailable.

The new review takes a minute or two to arrive, so don't conclude nothing
happened from an immediate poll. Two traps when checking whether the request
registered:

- REST `requested_reviewers` lists only Users, never Bots, so a pending
  Copilot request reads as an empty array there. Check GraphQL
  `reviewRequests` instead — the bot's login is
  `copilot-pull-request-reviewer` — or simply wait for the review to post.
- The request works on a **merged** PR too, so a review can land after you've
  merged. Ask before merging anyway: a finding that arrives afterwards needs a
  whole new PR to act on.

So "no new comments" after a push means nobody looked again, not that the fix
was approved.
