# Dotfiles

Managed with GNU Stow using a `home/` package, so files map to `$HOME`.
Homebrew dependencies are tracked in a curated `Brewfile`.

## Structure

- `home/.config/...` -> `~/.config/...`
- `home/.zshrc` -> `~/.zshrc` (same for other home dotfiles)
- `Brewfile` -> curated Homebrew packages for this setup

## Usage

```bash
git clone <your-repo-url> ~/.dotfiles
cd ~/.dotfiles
./bootstrap.sh
```

## Commands

- `./bootstrap.sh` - apply `Brewfile`, stow `home`, then run `mise install` for global tools
- `./scripts/stow.sh` - stow `home`
- `./scripts/restow.sh` - restow `home` after file moves/renames
- `./scripts/unstow.sh` - remove symlinks managed by `home`
- `mise run check` - shellcheck the scripts and check nvim Lua formatting (tools pinned in the repo-root `mise.toml`)

## Brew bundle

- `Brewfile` is intentionally minimal and curated.
- Homebrew itself is installed via external curl script and is not managed by `Brewfile`.
- CLI dev tools are mise-managed via `home/.config/mise/config.toml`, not via `Brewfile`.
- Check/install from repo root:

```bash
HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --file ./Brewfile --no-upgrade || \
  HOMEBREW_NO_AUTO_UPDATE=1 brew bundle --file ./Brewfile --no-upgrade
```

## Global commands

Commands in `home/.local/bin/` are Stow-managed and symlinked to `~/.local/bin`.

- `mise-upgrade-sync` - commits and pushes the mise config after `mise upgrade --bump` (called by the `mise()` wrapper in `.zshrc`)
- `work start [office|home] | stop | status` - workday switch: caffeinate, colima, 1Password, FortiClient VPN; `work-start.sh`/`work-stop.sh` are Raycast wrappers
- `workspace [dir] [name]` - opens a Rex session with three shell tabs

## Global CLI tools

Managed by mise via `home/.config/mise/config.toml` (stowed to `~/.config/mise/config.toml`).

- `mise install` - install everything pinned in the manifest
- `mise upgrade` - upgrade installed tools
