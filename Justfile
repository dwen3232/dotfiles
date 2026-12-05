BREWFILE := "Brewfile"

# List all recipes
_:
    @just --list --unsorted


# Installs Homebrew if needed
install-brew:
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v brew >/dev/null || [ -x /opt/homebrew/bin/brew ] || [ -x /usr/local/bin/brew ]; then
      echo "Homebrew is already installed."
      exit 0
    fi

    echo "Installing Homebrew..."
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"


# Trusts third-party Homebrew taps before installing from them
trust-taps: install-brew
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v brew >/dev/null; then
      eval "$(brew shellenv)"
    elif [ -x /opt/homebrew/bin/brew ]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    else
      eval "$(/usr/local/bin/brew shellenv)"
    fi

    for tap in rjyo/moshi; do
      HOMEBREW_NO_AUTO_UPDATE=1 brew tap "$tap"
      HOMEBREW_NO_AUTO_UPDATE=1 brew trust "$tap"
    done


# Installs Brewfile dependencies without upgrading existing packages
bundle-install: trust-taps
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v brew >/dev/null; then
      eval "$(brew shellenv)"
    elif [ -x /opt/homebrew/bin/brew ]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    else
      eval "$(/usr/local/bin/brew shellenv)"
    fi

    HOMEBREW_NO_AUTO_UPDATE=1 brew bundle install --file {{BREWFILE}} --no-upgrade


# Starts services needed for Moshi hooks and SSH/Mosh host access
setup-moshi-services: bundle-install
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v brew >/dev/null; then
      eval "$(brew shellenv)"
    elif [ -x /opt/homebrew/bin/brew ]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    else
      eval "$(/usr/local/bin/brew shellenv)"
    fi

    brew services restart moshi-hook
    if [ "$(uname -s)" = "Darwin" ]; then
      moshi-hook host enable-ssh
    fi

    moshi-hook status
    moshi-hook host list || true
    echo "Run 'moshi-hook host setup' if no host pairing is listed."


# Installs agent-browser's managed browser after the npm package is present
install-agent-browser: bundle-install
    #!/usr/bin/env bash
    set -euo pipefail
    if ! command -v agent-browser >/dev/null 2>&1; then
      echo "agent-browser is not installed. Run 'just bundle-install' first."
      exit 1
    fi

    agent-browser install


# Keeps terminal-browser from symlinking its skill into the stowed skills dir
setup-terminal-browser: bundle-install
    #!/usr/bin/env bash
    set -euo pipefail
    if ! command -v terminal-browser >/dev/null 2>&1; then
      echo "terminal-browser is not installed. Run 'just bundle-install' first."
      exit 1
    fi

    state="${XDG_STATE_HOME:-$HOME/.local/state}/terminal-browser"
    mkdir -p "$state"
    echo no > "$state/skills-choice"

    for agent in .claude .codex .cursor .gemini; do
      link="$HOME/$agent/skills/terminal-browser"
      [ -L "$link" ] && rm -f "$link"
    done

    echo "terminal-browser will not install its own skill; use dot-claude/skills/terminal-browser"


# Diffs the vendored terminal-browser skill against the one the CLI ships
diff-terminal-browser-skill:
    #!/usr/bin/env bash
    set -euo pipefail
    shipped="$(ls -d "$(brew --prefix)"/Caskroom/terminal-browser/*/terminal-browser/skills/default/terminal-browser/SKILL.md | tail -1)"
    diff -u "$shipped" dot-claude/skills/terminal-browser/SKILL.md || true


# Installs the gh-stack extension for managing stacked PRs
install-gh-stack: bundle-install
    #!/usr/bin/env bash
    set -euo pipefail
    if ! command -v gh >/dev/null 2>&1; then
      echo "gh is not installed. Run 'just bundle-install' first."
      exit 1
    fi

    if gh extension list | grep -q "github/gh-stack"; then
      exit 0
    fi

    gh extension install github/gh-stack


# Ensures Claude Code's native binary is present after npm package install
install-claude-code: bundle-install
    #!/usr/bin/env bash
    set -euo pipefail
    if ! command -v claude >/dev/null 2>&1; then
      echo "claude is not installed. Run 'just bundle-install' first."
      exit 1
    fi

    if claude --version >/dev/null 2>&1; then
      exit 0
    fi

    package_root="$(npm root -g)/@anthropic-ai/claude-code"
    if [ ! -f "$package_root/install.cjs" ]; then
      echo "Claude Code postinstall script not found at $package_root/install.cjs"
      exit 1
    fi

    node "$package_root/install.cjs"
    claude --version >/dev/null


# Checks whether all Brewfile dependencies are installed
check-deps: trust-taps
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v brew >/dev/null; then
      eval "$(brew shellenv)"
    elif [ -x /opt/homebrew/bin/brew ]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    else
      eval "$(/usr/local/bin/brew shellenv)"
    fi

    HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --file {{BREWFILE}} --no-upgrade


# Upgrades all Brewfile dependencies
upgrade: trust-taps
    #!/usr/bin/env bash
    set -euo pipefail
    if command -v brew >/dev/null; then
      eval "$(brew shellenv)"
    elif [ -x /opt/homebrew/bin/brew ]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    else
      eval "$(/usr/local/bin/brew shellenv)"
    fi

    brew bundle upgrade --file {{BREWFILE}}


# Installs Oh My Zsh without mutating the tracked .zshrc
install-oh-my-zsh:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -d "$HOME/.oh-my-zsh" ]; then
      echo "Oh My Zsh is already installed."
      exit 0
    fi

    echo "Installing Oh My Zsh..."
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended


# Bootstraps the local machine to the repo's declared state
bootstrap: install-agent-browser setup-terminal-browser install-claude-code install-gh-stack sync-submodules install-oh-my-zsh
    @just stow-configs


# Syncs all submodules
sync-submodules:
    @git submodule update --init --recursive


# Creates symlinks in ~/.config/
stow-configs:
    @stow --restow --dotfiles --target=$HOME .


# Lists themes, or switches every themed tool to the named one
theme name="":
    #!/usr/bin/env bash
    set -euo pipefail
    current=$(cat themes/current)
    if [ -z "{{name}}" ]; then
      for f in themes/*.env; do
        t=$(basename "$f" .env)
        [ "$t" = "$current" ] && echo "* $t" || echo "  $t"
      done
      exit 0
    fi

    env_file="themes/{{name}}.env"
    [ -f "$env_file" ] || { echo "Unknown theme: {{name}}" >&2; exit 1; }
    NVIM= KITTY= BTOP= TUICR= OPENCODE= HERDR=
    source "$env_file"

    if [ -n "$NVIM" ]; then
      echo "return \"$NVIM\"" > dot-config/nvim/lua/dwen/theme.lua
    fi
    if [ -n "$KITTY" ]; then
      kitten themes --dump-theme "$KITTY" > dot-config/kitty/current-theme.conf
      pkill -USR1 -x kitty || true
    fi
    if [ -n "$BTOP" ]; then
      sed -i '' "s/^color_theme = .*/color_theme = \"$BTOP\"/" dot-config/btop/btop.conf
    fi
    if [ -n "$TUICR" ]; then
      sed -i '' "s/^theme = .*/theme = \"$TUICR\"/" dot-config/tuicr/config.toml
    fi
    if [ -n "$OPENCODE" ]; then
      cli_json=dot-config/opencode/cli.json
      jq --arg t "$OPENCODE" '.theme.name = $t' "$cli_json" > "$cli_json.tmp" && mv "$cli_json.tmp" "$cli_json"
    fi
    if [ -n "$HERDR" ]; then
      sed -i '' "/^\[theme\]/,/^\[/s/^name = .*/name = \"$HERDR\"/" dot-config/herdr/config.toml
      herdr server reload-config >/dev/null 2>&1 || true
    fi

    echo "{{name}}" > themes/current
    echo "Switched to {{name}}. Restart nvim, btop, tuicr, and opencode to pick it up."


# Deletes symlinks in ~/.config/
unstow-configs:
    @stow --delete --dotfiles --target=$HOME .
