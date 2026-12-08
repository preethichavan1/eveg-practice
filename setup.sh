#!/usr/bin/env bash
# Run once on each new KodeKloud server: bash setup.sh
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"

$SUDO apt-get update -y
$SUDO apt-get install -y curl unzip git tmux

# Unpack the practice code (never overwrites files you have already changed)
[ -f "$REPO/mini-eveg.zip" ] && unzip -n -q "$REPO/mini-eveg.zip" -d "$REPO"
[ -f "$REPO/mini-eveg-days.zip" ] && unzip -n -q "$REPO/mini-eveg-days.zip" -d "$REPO/mini-eveg-days"
[ -f "$REPO/mini-eveg/go.mod" ] || { echo "mini-eveg.zip is missing from $REPO"; exit 1; }
[ -d "$REPO/mini-eveg-days/day2" ] || { echo "mini-eveg-days.zip is missing from $REPO"; exit 1; }

mkdir -p "$HOME/tools/bin"
cd "$HOME/tools"

# Go 1.24
curl -fsSL -o go.tar.gz https://go.dev/dl/go1.24.0.linux-amd64.tar.gz
tar -xzf go.tar.gz

# Terraform (skipped if the server already has it)
if ! command -v terraform >/dev/null; then
curl -fsSL -o terraform.zip https://releases.hashicorp.com/terraform/1.9.8/terraform_1.9.8_linux_amd64.zip
unzip -o terraform.zip terraform -d bin
fi

# Temporal CLI
curl -sSf https://temporal.download/cli.sh | sh

LINE='export PATH="$HOME/tools/go/bin:$HOME/tools/bin:$HOME/.temporalio/bin:$PATH"'
grep -qxF "$LINE" "$HOME/.bashrc" || echo "$LINE" >> "$HOME/.bashrc"
eval "$LINE"

# Terraform must talk to Docker the Linux way, not the Windows way
for f in "$REPO"/mini-eveg-days/day*/infra/main.tf; do
  sed -i 's#npipe:////./pipe/docker_engine#unix:///var/run/docker.sock#' "$f"
done

# Never save Terraform state (it can hold passwords) to GitHub
[ -f "$REPO/.gitignore" ] || printf '.terraform/\n*.tfstate\n*.tfstate.*\n' > "$REPO/.gitignore"

go version
terraform version
temporal --version
docker version --format 'Docker {{.Server.Version}}' || echo "Docker is not running: use the Terraform and Ansible server image"
echo "Done. Now run: source ~/.bashrc"
