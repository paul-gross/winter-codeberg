# Codeberg issues

Raise Codeberg issues from a winter workspace using a precise, AI-native format. The `/wc-issue` skill drafts an issue from your current conversation and files it against the appropriate Codeberg repository via the [`tea`](https://gitea.com/gitea/tea) CLI.

## Path notation

Files in this extension are addressed with the `winter-codeberg:` prefix — for example, `winter-codeberg:/ai/issue-format.md`. Resolve to the on-disk path via the `# Winter Extensions` block in workspace `CLAUDE.md`; the local directory name varies (`./.winter/ext/codeberg/`, `./winter-codeberg/`, etc.).

## What this extension provides

- **`/wc-issue` skill** — drafts an issue from `$ARGUMENTS` plus conversation context, picks the target Codeberg repo (see [`ai/repo-selection.md`](./ai/repo-selection.md)), confirms with the user, and files via [`tea`](https://gitea.com/gitea/tea) (the `tea` convention is established by [winter-harness](https://codeberg.org/pgross/winter-harness)).
- **AI-native issue format** — YAML metadata + Context + Current/Desired Behavior + checklist Acceptance Criteria + Out of Scope + References. Full spec at [`ai/issue-format.md`](./ai/issue-format.md).

## Prerequisites

- [`tea`](https://gitea.com/gitea/tea) installed and authenticated against `codeberg.org`. Run `tea login add` once per host before first use.
- [`yq`](https://github.com/mikefarah/yq) — used by the snippets in `ai/tea-cli.md` to parse `tea`'s YAML output and the `~/.config/tea/config.yml` token.

Full conventions in [ai/index.md](./ai/index.md).
