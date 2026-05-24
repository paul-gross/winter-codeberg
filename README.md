# winter-codeberg

A [winter](https://codeberg.org/pgross/winter) extension that adds Codeberg issue-raising to a winter workspace: a precise, AI-native issue format and a single skill, `/wc-issue`, that drafts and files an issue against the right repo.

## Features

- **AI-native issue format** — YAML metadata block + Context + Current/Desired Behavior + checklist Acceptance Criteria + explicit Out of Scope + code References. Structured enough for an agent to parse; readable enough for humans.
- **Smart repo selection** — infers the target Codeberg repo from conversation context (files discussed, commands referenced, recently-edited worktrees) and resolves to a real Codeberg URL via the workspace's `.winter/config.toml`. Falls back to the workspace repo as a catch-all when no project is implicated.
- **One skill, no ceremony** — `/wc-issue <freeform description>` drafts a complete issue from the current conversation, confirms the target repo and content with you, and files via `tea`.

## Installation

Add to the workspace's `.winter/config.toml`:

```toml
[[standalone_repository]]
name = "winter-codeberg"
url = "git@codeberg.org:pgross/winter-codeberg.git"
```

Then run `winter ws init`. The skill becomes available as `/wc-issue`.

## Prerequisites

- [`tea`](https://gitea.com/gitea/tea) installed and authenticated against `codeberg.org`:
  ```
  tea login add --name codeberg --url https://codeberg.org --token <your-token>
  ```

Run `winter doctor` to verify — this extension contributes probes for the `tea` binary, the `codeberg` login entry, and `codeberg.org` reachability. It's the canonical "is my setup correct?" check before `/wc-issue`.

## How it works

When you run `/wc-issue <description>`:

1. **Target repo** — picked per [`ai/repo-selection.md`](./ai/repo-selection.md). You confirm before filing.
2. **Draft body** — generate title and body in the AI-native format using `$ARGUMENTS`, conversation context, and codebase knowledge (file paths, components).
3. **Confirm** — show the draft, let you tweak title/labels.
4. **File** — `tea issue create` against the confirmed repo, return the URL.

See [`index.md`](./index.md) for the full layout and [`ai/issue-format.md`](./ai/issue-format.md) for the format spec — both auto-loaded into every Claude session that runs in a winter workspace with this extension installed.
