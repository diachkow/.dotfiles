# Consolidated PATH setup
export BUN_INSTALL="$HOME/.bun"
typeset -U path PATH
path=(
    /opt/homebrew/bin
    /opt/homebrew/sbin
    "$HOME/.local/bin"
    "$HOME/.spicetify"
    "$HOME/go/bin"
    "$BUN_INSTALL/bin"
    $path
)

# Shell options (the subset of oh-my-zsh defaults this config relied on)
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=10000
setopt extended_history hist_expire_dups_first hist_ignore_dups hist_ignore_space hist_verify share_history
setopt auto_cd auto_pushd pushd_ignore_dups pushd_minus
setopt always_to_end complete_in_word interactive_comments long_list_jobs no_flow_control
alias -- -='cd -'

# Completion (before anything that calls compdef: gcloud, bun, ngrok)
fpath=(/opt/homebrew/share/zsh/site-functions $fpath)
autoload -Uz compinit && compinit
zmodload zsh/complist
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|=*' 'l:|=* r:|=*'
bindkey -M menuselect '^[[Z' reverse-menu-complete

# Key bindings: emacs mode, prefix history search on Up/Down, Ctrl-X Ctrl-E to edit in $EDITOR
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search edit-command-line
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
zle -N edit-command-line
bindkey '^[[A' up-line-or-beginning-search '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search '^[OB' down-line-or-beginning-search
bindkey '^[[3~' delete-char
bindkey '^X^E' edit-command-line

[[ -f /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# The next line updates PATH for the Google Cloud SDK.
if [ -f "$HOME/google-cloud-sdk/path.zsh.inc" ]; then . "$HOME/google-cloud-sdk/path.zsh.inc"; fi

# The next line enables shell command completion for gcloud.
if [ -f "$HOME/google-cloud-sdk/completion.zsh.inc" ]; then . "$HOME/google-cloud-sdk/completion.zsh.inc"; fi
# gitignore.io CLI tool integration
function gi() {
    if (( $# == 0 )); then
        print "usage: gi python,node,macos"
        return 1
    fi

    curl -fsSL "https://www.toptal.com/developers/gitignore/api/${(j:,:)@}"
    print
}


# Add MYVIMRC variable to env
export MYVIMRC=$HOME/.config/nvim/init.lua

# Add shortcut for faster venv activation for Python
# 'ave' stands for 'activate virtual environment'
function ave() {
    local activate_script="$PWD/.venv/bin/activate"

    if [[ ! -f "$activate_script" ]]; then
        print "No virtual environment found at $activate_script"
        return 1
    fi

    print "Activating virtual environment"
    source "$activate_script"

    if [[ ":$PYTHONPATH:" != *":$PWD:"* ]]; then
        export PYTHONPATH="${PYTHONPATH:+$PYTHONPATH:}$PWD"
    fi
}

function eval_if_cmd() {
    local cmd="$1"
    shift

    (( $+commands[$cmd] )) || return 0
    eval "$("$cmd" "$@")"
}

# Add ngrok completions
eval_if_cmd ngrok completion

# Set up fzf key bindings and fuzzy completion
eval_if_cmd fzf --zsh

# Install zoxide (the 'z' command) instead of 'cd'
eval_if_cmd zoxide init --cmd cd zsh

# Set up `eza` instead of `ls`
alias ls='eza'
export EZA_CONFIG_DIR="$HOME/.config/eza"

# Set up `bat` instead of `cat`
alias cat='bat'

# Activate starship prompt
if [[ -o interactive && "${TERM:-}" != "dumb" ]]; then
    eval_if_cmd starship init zsh
fi

# Diary aliases/configuration
export DIARY_HOME=$HOME/Personal/diary
alias diary='cd $DIARY_HOME && nvim $DIARY_HOME/$(date +%Y-%m-%d).md'

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# Colima
export DOCKER_HOST="unix://${HOME}/.colima/docker.sock"

# Set default editor
export EDITOR="nvim"

# Pi web tools (websearch via Exa's public MCP endpoint)
export PI_WEB_TOOLS_EXA_ENDPOINT="https://mcp.exa.ai/mcp"

# Catppuccin Mocha color scheme
export FZF_DEFAULT_OPTS='
  --color fg:#cdd6f4,bg:#1e1e2e
  --color bg+:#313244,fg+:#cdd6f4
  --color hl:#f38ba8,hl+:#a6e3a1
  --color pointer:#f5e0dc,info:#cba6f7
  --color prompt:#89b4fa,spinner:#f5e0dc,marker:#a6e3a1,header:#89dceb
  --color gutter:#1e1e2e,border:#585b70
  --border
  --height 13'

# Initialize mise via shims: stable executable paths (~/.local/share/mise/shims)
# that resolve the installed version at exec time. Long-lived processes (e.g.
# coding harnesses in terminal panes) keep working after `mise upgrade <tool>` —
# no rehash/reshim/PATH refresh needed, since the shim path never changes.
eval_if_cmd mise activate --shims zsh

# Wrap `mise` to auto-commit & push the dotfiles-managed config after
# `mise upgrade <tools> --bump` (see ~/.local/bin/mise-upgrade-sync).
function mise() {
  if [[ $1 == (upgrade|up) ]] && [[ "$*" == *--bump* ]]; then
    command mise "$@"
    local rc=$?
    if (( rc == 0 )); then
      mise-upgrade-sync
    fi
    return $rc
  fi
  command mise "$@"
}

# OpenCode V2 work launcher. Replaces `oc -p work` — V2 has no OPENCODE_CONFIG_DIR
# profile layering. Loads secret-backed env, then launches the V2 binary (`opencode2`)
# so the wrapper itself can be called `opencode` without recursion. The subshell keeps
# the tokens out of the interactive shell.
function opencode() (
  local tok file
  for tok in BACKSTAGE_API_TOKEN JIRA_API_TOKEN; do
    file="$HOME/.secrets/$tok"
    if [[ ! -r "$file" ]]; then
      print -u2 "opencode: missing required token file: $file"
      exit 1
    fi
    export "$tok=$(<"$file")" # $(<...) trims trailing newlines; never sources the file
  done
  opencode2 "$@"
)

# Teach skill: learning workspace root
export TEACH_LEARNINGS_DIR="$HOME/obsidian/Personal/research/learnings"

# Must stay last: wraps widgets defined above
[[ -f /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh


