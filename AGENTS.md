# AGENTS.md

## Repo Intent
- Personal dotfiles repo, managed with GNU Stow.
- `home/` mirrors `$HOME`; stow links these files into the live environment.

## Key Paths
- `home/.agents/skills/` shared agent skills (pi, opencode and Cursor all read `~/.agents/skills`); `home/.config/opencode/skills/` skills for opencode and Cursor only, not pi (work skills, `module-design`, `test-quality`); `home/.cursor/skills/` holds symlinks to them.
- `home/.config/**` app configs (nvim, opencode, rex, starship).
- `home/.local/bin/*` helper scripts: `mise-upgrade-sync`, `work` (+ `work-start.sh`/`work-stop.sh` Raycast wrappers), `workspace`.
- `Brewfile` curated Homebrew bundle manifest (minimal/intended deps only).
- `scripts/stow.sh`, `scripts/restow.sh`, `scripts/unstow.sh` for symlink lifecycle.
- `home/.config/mise/config.toml` global mise tool manifest (uv, bun, node, go, opencode, pnpm + npm/pypi CLI tools); `bootstrap.sh` applies `Brewfile` (when `brew` exists), runs stow, then runs `mise install` when `mise` exists.

## Agent Workflow
1. Edit files under `home/` (or repo scripts) only.
2. If files were moved/renamed, run `./scripts/restow.sh`.
3. For normal apply, run `./scripts/stow.sh`.

## Commands
- `./bootstrap.sh`
- `./scripts/stow.sh`
- `./scripts/restow.sh`
- `./scripts/unstow.sh`
- `HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --file ./Brewfile --no-upgrade`
- `HOMEBREW_NO_AUTO_UPDATE=1 brew bundle --file ./Brewfile --no-upgrade`
- `mise run check` lints shell scripts and checks nvim Lua formatting (repo-root `mise.toml`, not stowed).

## Brewfile Policy
- Keep `Brewfile` curated/minimal; avoid machine-wide dumps without review.
- Homebrew itself is installed via external curl script, not via `Brewfile`.
- CLI dev tools (uv, bun, opencode, pnpm, etc.) are mise-managed via `home/.config/mise/config.toml`, not via `Brewfile`.

## Conventions
- Bash: `#!/usr/bin/env bash` + `set -euo pipefail`, quote vars, compute script dir.
- Lua (Neovim): follow `home/.config/nvim/stylua.toml` (2 spaces, 120 cols, prefer double quotes).
- Keep diffs small and scoped; avoid broad refactors.

## Sensitive Areas
- `home/.gitconfig*` contains identity/SSH settings.
- `home/.config/opencode/opencode.jsonc` controls opencode permission policy.
- Any `home/` change affects real machine config after stow.

## Validation
- No repo-wide CI/test pipeline.
- Validate touched area only (for stow changes: run stow/restow and check for conflicts); run `mise run check` after editing shell or nvim Lua.
