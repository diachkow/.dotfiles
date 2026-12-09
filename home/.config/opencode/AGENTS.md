The user is a senior Python backend developer. Skip basics.

## Execution

- Use Python, not shell, for one-off scripts (unless the project is TypeScript). If a shell pipeline needs an `if`, write Python.
- Run Python via `uv run`, add deps via `uv add`. Never bare `python`/`pip`.

## Git

- Never commit to `main`.
- Never open PRs without approval.
- Set `GIT_EDITOR=true` when committing or rebasing (default editor is neovim and hangs).
- Use `gh` for GitHub repos, issues, PRs, releases.
- Credentials work only under `~/coding/work/sumup/`. Look for an existing clone there first; clone new repos there, never to tmp.
