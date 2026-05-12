# Tea CLI Notes

Just the things specific to filing issues against Codeberg via `/wc-issue`. The agent already knows `tea`'s general surface.

## One-time setup

```
tea login add --name codeberg --url https://codeberg.org --token <personal-access-token>
```

Get the token from https://codeberg.org/user/settings/applications → "Generate New Token" with at least the `repository` and `issue` scopes.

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

Labels must already exist on the target repo. `tea issue create --labels` rejects any label that isn't defined — use `tea labels list` first to probe, and drop missing labels rather than erroring out.

## Codeberg-specific failure modes

| Error | Cause | Recovery |
|-------|-------|----------|
| `Cannot find repository: <owner>/<name>` | Repo doesn't exist or you lack access | Ask user to create it or correct the target |
| `label "<x>" does not exist` | Label not yet defined on the repo | Drop the label and file without it; tell user to add the label after |
| `401 Unauthorized` | Token expired or `tea login` not set up for `codeberg` | Point user at the setup section above |
| `504 Gateway Timeout` | Codeberg under load | Check `tea issue list` to see whether the issue was actually created before retrying |
