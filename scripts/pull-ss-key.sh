#!/usr/bin/env bash
# Pull the ss key (id_ed25519_ss) from the Mac mini over Tailscale onto a new trusted Mac.
# Prerequisite: Tailscale connected (run setup-tailscale.sh first).
# Only the ss key is shared between trusted machines. GitHub keys are per machine and per account
# (id_ed25519_sahil87, id_ed25519_sahil-noon): generated on each machine, never copied.

set -euo pipefail

SSH_KEYS=(
    "id_ed25519_ss"
)

# MagicDNS short name: resolves on any tailnet member, keeps the tailnet's domain out of this public repo
KEY_SOURCE="${KEY_SOURCE:-sahils-mac-mini}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

check_tailscale() {
    if ! command -v tailscale &> /dev/null; then
        error "Tailscale not installed. Run setup-tailscale.sh first."
    fi

    if ! tailscale status &> /dev/null; then
        error "Tailscale not connected. Run setup-tailscale.sh first."
    fi

    if ! ping -c 1 -W 5 "$KEY_SOURCE" &> /dev/null; then
        error "Cannot reach $KEY_SOURCE via Tailscale. Is the Mac Mini online?"
    fi
}

check_existing_keys() {
    local all_exist=true
    for key in "${SSH_KEYS[@]}"; do
        if [[ ! -f "$HOME/.ssh/$key" ]]; then
            all_exist=false
            break
        fi
    done

    if $all_exist; then
        warn "All SSH keys already exist in ~/.ssh/"
        read -p "Overwrite? (y/N) " -n 1 -r
        echo
        [[ $REPLY =~ ^[Yy]$ ]] || exit 0
    fi
}

pull_keys() {
    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"

    info "Pulling SSH keys from $KEY_SOURCE..."
    if ! ssh-keygen -F "$KEY_SOURCE" &> /dev/null; then
        warn "$KEY_SOURCE's host key is not in known_hosts yet. ssh will show its fingerprint:"
        warn "accept it only if it matches one read from a trusted source: another trusted Mac"
        warn "(ssh-keygen -F $KEY_SOURCE -l) or the mini itself (ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub)."
    fi

    for key in "${SSH_KEYS[@]}"; do
        info "  Fetching $key..."
        scp "sahil@${KEY_SOURCE}:~/.ssh/${key}" \
            "$HOME/.ssh/${key}"
        scp "sahil@${KEY_SOURCE}:~/.ssh/${key}.pub" \
            "$HOME/.ssh/${key}.pub"
        chmod 600 "$HOME/.ssh/${key}"
        chmod 644 "$HOME/.ssh/${key}.pub"
    done

    info "SSH keys installed successfully!"
}

print_next_steps() {
    echo
    info "Next steps:"
    echo "  1. Generate this machine's own GitHub keys (lifetracker guides/setup_1trusted/mac.md, step 3)"
    echo "  2. Then test: ssh -T git@github.com  and  ssh -T git@github.com-work"
}

main() {
    echo "=== Pull the ss key via Tailscale ==="
    echo
    check_tailscale
    check_existing_keys
    pull_keys
    print_next_steps
}

main "$@"
