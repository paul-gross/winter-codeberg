# Tea CLI Notes

Just the things specific to filing issues against Codeberg via `/wc-issue`. The agent already knows `tea`'s general surface.

Workspace-wide conventions live in `workspace:/ai/codeberg.md` (canonical label set with colors, capability matrix for what `tea issues` supports vs. requires Forgejo API). Read it alongside this file.

## Heads-up: `tea`'s singular/plural shapes are inconsistent

This is an **upstream `tea` quirk**, not a winter convention. `tea`'s
subcommand surface uses singular nouns for some operations and plural
for others, and there is no symmetric "use plural everywhere" rule we
can apply. Use the per-command reality table below — copy invocations
verbatim, don't extrapolate.

| Operation | Working form | Notes |
|-----------|--------------|-------|
| Create an issue | `tea issue create ...` | singular; **action verb** |
| List / query issues | `tea issues list ...` | plural; for the listing surface |
| Fetch one issue by number | `tea issues --fields ... <N>` | plural; no `show` / `view` subcommand exists |
| List labels | `tea labels list ...` | plural |
| Create a label | `tea labels create ...` | plural — note this is plural, unlike `tea issue create` |
| Edit / relabel an existing issue | *(no `tea` subcommand)* | use Forgejo HTTP API — see *Re-labeling* below |

If an invocation returns "unknown command" or an empty result that
doesn't match this table, suspect upstream `tea` has changed shape;
re-derive the right form from `tea --help` and update this file rather
than working around it in the skill.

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
  --login codeberg \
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

`--output yaml` (or `json`) is essential for multi-line bodies — the default human renderer truncates. Note the **plural** `tea issues` for query/fetch — see the per-command table above; the singular `tea issue` does work but only for the `create` action.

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
| `504 Gateway Timeout` | Codeberg under load | Check `tea issues list` to see whether the issue was actually created before retrying |
