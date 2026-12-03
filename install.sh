#!/bin/bash

set -eux

PREFIX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Trust mise config files to prevent interactive prompts
if command -v mise >/dev/null 2>&1; then
  mise trust /workspaces/mmwebsite 2>/dev/null || true
  mise trust ~/.config/mise/config.toml 2>/dev/null || true
fi

FILES_TO_LINK=(bashrc vimrc tmux.conf zshrc vim/coc-settings.json inputrc profile bash_profile ssh/rc)

for FILE in "${FILES_TO_LINK[@]}"; do

  FROM="$HOME/.$FILE"
  rm -f "$FROM"
  mkdir -p "$(dirname "$FROM")"
  ln -sf "$PREFIX/$FILE" "$FROM"

done

WEZTERM="$HOME/.config/wezterm"
mkdir -p "$WEZTERM"
ln -sf $PREFIX/wezterm/wezterm.lua "$WEZTERM/wezterm.lua"

HAMMERSPOON="$HOME/.hammerspoon"
mkdir -p "$HAMMERSPOON"
ln -sf $PREFIX/hammerspoon/init.lua "$HAMMERSPOON/init.lua"

OHMYPOSH="$HOME/.config/oh-my-posh/themes"
mkdir -p "$OHMYPOSH"
ln -sf $PREFIX/oh-my-posh/themes/theme.omp.json "$OHMYPOSH/theme.omp.json"

WORKMUX="$HOME/.config/workmux"
mkdir -p "$WORKMUX"
ln -sf $PREFIX/workmux/config.yaml "$WORKMUX/config.yaml"

CLAUDE_DIR="$HOME/.claude"
mkdir -p "$CLAUDE_DIR/skills"
ln -sf "$PREFIX/claude/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md"
# -n replaces an old link to a directory instead of linking inside it.
ln -sfn "$PREFIX/claude/skills/fold" "$CLAUDE_DIR/skills/fold"
ln -sfn "$PREFIX/claude/skills/daily-update" "$CLAUDE_DIR/skills/daily-update"

mkdir -p "$HOME/local/bin"

mkdir -p "$HOME/.local/bin"
ln -sf "$PREFIX/bin/dev-here" "$HOME/.local/bin/dev-here"
ln -sf "$PREFIX/bin/claude-or-resume" "$HOME/.local/bin/claude-or-resume"

mkdir -p "$HOME/.vimtmp"

nvim_conf_dir="$HOME/.config/nvim"
# Simplify after deployed to all environments
if [[ -d $nvim_conf_dir && ! -L $nvim_conf_dir ]]; then
  unlink "$nvim_conf_dir/init.vim"
  rmdir "$nvim_conf_dir"
elif [[ ! -L $nvim_conf_dir ]]; then
  echo "$nvim_conf_dir should create symlink"
  ln -sf $PREFIX/nvim "$nvim_conf_dir"
fi

# --- Install system packages ---

if [ "$(uname)" == "Darwin" ]; then
  # Homebrew needs the Command Line Tools. xcode-select --install only opens
  # an installer dialog, so stop and let the user run this script again.
  if ! xcode-select -p >/dev/null 2>&1; then
    xcode-select --install
    echo "Install the Command Line Tools from the dialog, then run install.sh again." >&2
    exit 1
  fi
  brew upgrade
  brew install go
  brew install jandedobbeleer/oh-my-posh/oh-my-posh
  brew install --cask karabiner-elements
  mkdir -p $PREFIX/.config/karabiner
  ln -sf $PREFIX/karabiner/karabiner.json ~/.config/karabiner/karabiner.json
  brew install tree
  brew install tree-sitter-cli  # required by nvim-treesitter (main branch) to compile parsers
  brew install tmux
  brew install bat
  brew install ripgrep
  brew install --cask font-jetbrains-mono-nerd-font
  brew install bash
  brew install bash-completion
  brew install cpm
  brew install openssl
  brew install hashicorp/tap/hashicorp-vagrant
  brew install git-lfs
else
  sudo apt-get update
  sudo apt install -y unzip
  sudo apt install -y pipx
  cd /tmp || exit
  curl -s https://ohmyposh.dev/install.sh | bash -s
  sudo apt install -y tmux
  sudo apt install -y python3-pyx
  cd -
fi

# --- Run sub-installers before using the tools they provide ---

./installer/ubi.sh
./installer/nvim.sh
./installer/claude.sh
./installer/workmux.sh
./configure/git.sh
./configure/git-hooks.sh

# --- Set up tools that depend on the installers above ---

alias ls='ls --color=auto'

if command -v go >/dev/null 2>&1; then
  go install mvdan.cc/sh/v3/cmd/shfmt@latest || true
fi

if command -v pipx >/dev/null 2>&1; then
  pipx install vim-vint || true
fi

if command -v npm >/dev/null 2>&1; then
  npm install -g @openai/codex || true
fi

# Install vim plugins (nvim is now available from installer/nvim.sh)
curl -fLo ~/.vim/autoload/plug.vim --create-dirs \
  https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
if command -v nvim >/dev/null 2>&1; then
  nvim --headless +'PlugInstall --sync' +qa
  nvim --headless +':GoUpdateBinaries' +qa || true  # Allow failure if Go plugin not installed
fi

# --- tmux plugin management ---

LOCALCHECKOUT=~/.tmux/plugins/tpm
if [ ! -d $LOCALCHECKOUT ]; then
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
else
  pushd $LOCALCHECKOUT >/dev/null
  git pull origin master
  popd >/dev/null
fi

# tmux needs to be running in order to source a config file etc
# automatically update plugins
tmux kill-session -t CI 2>/dev/null || true
tmux new-session -d -s CI
tmux ls

~/.tmux/plugins/tpm/bin/install_plugins
~/.tmux/plugins/tpm/bin/update_plugins all
~/.tmux/plugins/tpm/bin/clean_plugins

# Reload after the plugin steps, so plugins installed in this run load.
tmux source ~/.tmux.conf

tmux kill-session -t CI

{ set +x; } 2>/dev/null
echo "🏁 INSTALLER FINISHED"
