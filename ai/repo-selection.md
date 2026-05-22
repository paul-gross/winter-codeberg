# Repo Selection

How `/wc-issue` decides which Codeberg repository to file against.

The skill almost always runs from the workspace root, so the working directory's git remote is uninformative (it points at the workspace itself). The real signal is **what the conversation has been about** — which project, command, file, or worktree.

## The rule

1. **Infer the project from the conversation.**
   - Identify the project the user is filing an issue *about*: the repo whose code, commands, behavior, or files the conversation has been discussing.
   - Resolve the project's short name to a Codeberg `<owner>/<name>` by reading `workspace:/.winter/config.toml`. Match against `[[project_repository]].name`; the matching `url` is authoritative.
   - If the issue is genuinely workspace-level (not about any single project), use the workspace's own repo as the catch-all.
2. **Check the inferred repo's `CONTRIBUTING.md` for explicit routing.**
   - Open `CONTRIBUTING.md` at the root of the inferred repo (in whichever worktree has it checked out). If it routes issues elsewhere — "file bugs at `<owner>/<name>`", "use the tracker at <URL>", a `## Issues` section — surface that to the user at confirmation alongside the inferred target.
   - If `CONTRIBUTING.md` is silent on issue routing, ignore it.
3. **Confirm with the user before filing.**
   - Always show the inferred target (and the `CONTRIBUTING.md`-routed target if different) and offer to override. Never file silently.

## Signals for inferring the project

In rough order of strength:

- **File paths in the conversation** — edits or reads in `alpha/winter-codeberg/`, `beta/winter-product/`, or `.winter/ext/<name>/` map directly to the corresponding project.
- **Repo names mentioned by name** — "the winter-codeberg extension", "winter-cli's connect command".
- **Components or commands discussed** — map mention → target repo:
  - `winter` CLI commands (`winter ws *`, `winter repo *`, `winter dashboard`) → `pgross/winter`
  - `/wc-issue`, codeberg conventions, issue format → `pgross/winter-codeberg`
  - `/wf-blizzard`, `/wf-thaw`, `/wf-cold-review`, `/wf-harness-review`, `/wf-commit`, blizzard team agents (architect, developer, …) → `pgross/winter-workflow`
  - `/wp-refine`, `/wp-todo`, backlog / work-item model → `pgross/winter-product`
  - `./up` / `./down` / `./status`, tmux service orchestration, `workflow.sh` → `pgross/winter-service-tmux`
  - Python conventions (DI, repository pattern, error handling), exemplars → `pgross/winter-harness`
- **Workflow position** — if the user just finished work in a worktree, that worktree's project is the most likely target.

If multiple signals point to different repos, surface the candidates at confirmation rather than picking blindly.

## When nothing points to a specific project

If the conversation hasn't been about any specific project — cross-project gripes, workspace-level meta-work, "remind me to do X later" — the catch-all is the workspace repo itself. Resolve via the workspace's own remote in `workspace:/.winter/config.toml`, or fall back to `pgross/winter-workspace` if no remote is configured.

## Override

The user can always answer the confirmation prompt with a different `<owner>/<name>` pair. Use the override verbatim; don't re-apply the rule to it.
