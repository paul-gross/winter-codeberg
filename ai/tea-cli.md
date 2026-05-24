# Tea CLI Notes

Just the things specific to filing issues against Codeberg via `/wc-issue`. The agent already knows `tea`'s general surface.

Workspace-wide conventions live in `workspace:/ai/codeberg.md` (canonical label set with colors, capability matrix for what `tea issues` supports vs. requires Forgejo API). Read it alongside this file.

## Heads-up: positional args must come AFTER flags

This is an **upstream `tea` (urfave/cli) quirk**, not a winter convention. `tea` only parses flags that appear **before** the positional argument; flags placed after are silently dropped. The failure mode looks like a login problem because `tea` then falls back to git-remote discovery (which can't find the repo) and emits a misleading `NOTE: no gitea login detected, falling back to login 'codeberg'` banner before erroring on `Remote repository required: Specify ID via --repo or execute from a local git repo.`

```
# WRONG — --repo is dropped, fails with the misleading login banner
tea issues 6 --repo pgross/winter-harness

# RIGHT — positional index is the last token
tea issues --repo pgross/winter-harness 6
```

`tea issue` and `tea issues` are aliases — either works for any operation (`list`, `create`, fetch-by-number, etc.). This file uses `tea issues` for consistency; the choice is style, not correctness. The one real surface fact worth knowing: there is **no** `tea issues show` / `view` subcommand. Fetching one issue by number is plain `tea issues <N>` with `--fields` to control the renderer (see *Viewing an existing issue* below).

## One-time setup

```
tea login add --name codeberg --url https://codeberg.org --token <personal-access-token>
```

Get the token from https://codeberg.org/user/settings/applications → "Generate New Token" with at least the `repository` and `issue` scopes.

**Verify with `winter doctor`.** This extension contributes probes for the `tea` binary, the `codeberg` login entry, and `codeberg.org` reachability — the canonical "is my setup correct?" check before `/wc-issue`. The probe lives at `scripts/doctor.sh` and is registered via `doctor = "scripts/doctor.sh"` in `winter-ext.toml`. Reachability is a `warn`-level probe — a transient network blip won't block `/wc-issue`.

## Filing an issue

The recommended invocation — `--description` reads from a file to keep multi-line markdown intact without shell-quoting hell:

```
tea issue create \
  --repo <owner>/<name> \
  --title "<title>" \
  --description "$(cat /tmp/issue-body.md)" \
  --labels "type:feature,complexity:small"
```

Labels must already exist on the target repo. `tea issue create --labels` rejects any label that isn't defined. **Prefer bootstrapping** the canonical workspace label set when a label is missing rather than silently dropping it (see *Bootstrapping the canonical label set* below). Fall back to dropping the label only if the user declines.

## Viewing an existing issue

`tea` does **not** have an `issue show` / `issue view` subcommand — both fail. Use `tea issues` with explicit fields:

```
# get one issue's body + metadata
tea issues --repo <owner>/<name> --fields title,body,labels,state --output yaml <N>

# or list with bodies
tea issues list --repo <owner>/<name> --fields title,body --output yaml
```

`--output yaml` (or `json`) is essential for multi-line bodies — the default human renderer truncates. The positional `<N>` goes at the **end** — see the heads-up above; flags after a positional are silently dropped.

## Bootstrapping the canonical label set

`workspace:/ai/codeberg.md` is the **single source of truth** for both label names and hex colors. The block below is a mirror — when it drifts from the workspace table, the workspace wins. Do not fork colors here or in any other extension doc.

When `tea issue create` rejects a label as undefined, **offer to create the full canonical set** rather than silently dropping. All eight labels in one block so a fresh repo lands on the canonical set in one shot:

```
tea labels create --repo <owner>/<name> --name "type:feature"        --color "0e8a16"
tea labels create --repo <owner>/<name> --name "type:bug"            --color "d73a4a"
tea labels create --repo <owner>/<name> --name "type:chore"          --color "cccccc"
tea labels create --repo <owner>/<name> --name "type:refactor"       --color "1d76db"
tea labels create --repo <owner>/<name> --name "type:spike"          --color "5319e7"
tea labels create --repo <owner>/<name> --name "complexity:trivial"  --color "ededed"
tea labels create --repo <owner>/<name> --name "complexity:small"    --color "fbca04"
tea labels create --repo <owner>/<name> --name "complexity:large"    --color "e99695"
```

The user shouldn't have to do this by hand for a fresh repo, and the canonical set keeps colors consistent across the ecosystem.

## Re-labeling or editing an existing issue

`tea` lacks `issue edit` / `issue label` subcommands. Use the Forgejo HTTP API directly:

```
# the token isn't exposed by `tea logins list` — read it from the on-disk config
TOKEN=$(yq '.logins[] | select(.name == "codeberg") | .token' ~/.config/tea/config.yml)

# add a label
curl -sS -X POST \
  -H "Authorization: token $TOKEN" \
  -H "Content-Type: application/json" \
  https://codeberg.org/api/v1/repos/<owner>/<name>/issues/<N>/labels \
  -d '{"labels":[<label-id-int>]}'

# label IDs come from:
tea labels --repo <owner>/<name> --output yaml | yq '.[] | {name, id}'
```

Confirm with the user before mutating an existing issue.

## Codeberg-specific failure modes

If `/wc-issue` fails, run `winter doctor` first — the `tea codeberg login` and `codeberg.org reachable` probes catch standing prerequisite breakage. The table below covers failures that only surface at file-time (token expired mid-session, transient `504`s, label-set drift, repo doesn't exist).

| Error | Cause | Recovery |
|-------|-------|----------|
| `Cannot find repository: <owner>/<name>` | Repo doesn't exist or you lack access | Ask user to create it or correct the target |
| `label "<x>" does not exist` | Label not yet defined on the repo | Drop the label and file without it; tell user to add the label after |
| `401 Unauthorized` | Token expired or `tea login` not set up for `codeberg` | Point user at the setup section above |
| `no gitea login detected, falling back to login 'codeberg'` + `Remote repository required` | Positional argument placed before `--repo` (urfave/cli drops post-positional flags). The login banner is misleading — the login is fine. | Move the positional to the end: `tea issues --repo X <N>`, not `tea issues <N> --repo X`. See the heads-up at the top of this file. |
| `504 Gateway Timeout` | Codeberg under load | Check `tea issues list` to see whether the issue was actually created before retrying |
