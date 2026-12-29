#!/usr/bin/env bash
# zsh + Oh My Zsh for azh: the shell, OMZ into azh's home, the two external
# plugins, and a GENERATED .zshrc carrying the User's settings (theme, plugins,
# aliases — declared below, not copied from the host). Runs after user.sh (azh
# must exist).
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq zsh

AZH_HOME=/home/azh
CUSTOM_PLUGINS=$AZH_HOME/.oh-my-zsh/custom/plugins
as_azh() { sudo -u azh env HOME=$AZH_HOME "$@"; }

# default shell for azh (mirrors the host)
usermod -s /usr/bin/zsh azh

as_azh git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$AZH_HOME/.oh-my-zsh"
as_azh git clone --depth 1 https://github.com/zsh-users/zsh-autosuggestions "$CUSTOM_PLUGINS/zsh-autosuggestions"
as_azh git clone --depth 1 https://github.com/zsh-users/zsh-syntax-highlighting "$CUSTOM_PLUGINS/zsh-syntax-highlighting"

# The User's settings, baked (kills the zsh-newuser-install wizard too):
install -o azh -g azh -m 0644 /dev/null "$AZH_HOME/.zshrc"
cat > "$AZH_HOME/.zshrc" <<'EOF'
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="gallifrey"
plugins=(git zsh-autosuggestions zsh-syntax-highlighting jsontools)
source $ZSH/oh-my-zsh.sh

alias configzsh="nano ~/.zshrc"
alias configgit="nano ~/.gitconfig"
alias configpi="nano ~/.pi"
alias reload="zsh"

export PATH="/home/azh/.local/bin:/home/azh/.pi/agent/bin:$PATH"

# pnpm (installed by pnpm.sh into $PNPM_HOME; shims land in $PNPM_HOME/bin)
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  ":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
EOF
chown azh:azh "$AZH_HOME/.zshrc"
