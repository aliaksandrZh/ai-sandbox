#!/usr/bin/env bash
# azh's ~/.gitconfig: the User's identity and aliases, carried from their
# host .gitconfig as it stands today (name and alias values follow the live
# environment). (init.templatedir and the git-lfs filter block are NOT
# carried — the templates dir is empty on the host and git-lfs is not installed
# there either.) gh auth happens inside the VM (ADR-0001).
set -euo pipefail

install -o azh -g azh -m 0644 /dev/null /home/azh/.gitconfig
cat > /home/azh/.gitconfig <<'EOF'
[user]
        email = aliaksandr.zhebit@gmail.com
        name = ai.aliaksandr.zhebit
[alias]
        ck = checkout
        revertlc = reset --hard HEAD~1
        drop = reset --soft HEAD~1
        logf = log --color --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold red)<%an>'
EOF
chown azh:azh /home/azh/.gitconfig
