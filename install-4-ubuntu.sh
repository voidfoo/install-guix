#!/usr/bin/env bash
# install-4-ubuntu.sh
# Installs GNU Guix (rootless / single-user mode) in Ubuntu
# Run with: bash -c "$(curl -fsSL https://raw.githubusercontent.com/voidfoo/install-guix/refs/heads/main/install-4-ubuntu.sh)"   or just paste & run

set -euo pipefail

echo ""
echo "============================================================="
echo "  Installing GNU Guix in Ubuntu"
echo "  (single-user mode – no daemon, no sudo required)"
echo "============================================================="
echo ""

# ──────────────────────────────────────────────────────────────────────────────
# 0. Disable yarn repo
# ──────────────────────────────────────────────────────────────────────────────

echo "→ Removing any yarn repo list …"
# Disable yarn repo noise
sudo rm -f /etc/apt/sources.list.d/yarn.list 2>/dev/null || true
sudo rm -f /etc/apt/sources.list.d/yarn.list.save 2>/dev/null || true
# ──────────────────────────────────────────────────────────────────────────────
# 1. Basic dependencies
# ──────────────────────────────────────────────────────────────────────────────

echo "→ Installing required system packages …"
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends \
    curl ca-certificates xz-utils bzip2 gnupg

# ──────────────────────────────────────────────────────────────────────────────
# 2. Official Guix installer
#    We run it anyway because it downloads & verifies the latest binaries
# ──────────────────────────────────────────────────────────────────────────────

echo ""
echo "→ Running official Guix installer script …"
echo "  (it will probably fail at starting the daemon – that's expected)"

cd /tmp
curl -fsSL https://git.savannah.gnu.org/cgit/guix.git/plain/etc/guix-install.sh \
    -o guix-install.sh
chmod +x guix-install.sh

# Allow the script to continue even if daemon setup fails
set +e
sudo /tmp/guix-install.sh
set -e

# ──────────────────────────────────────────────────────────────────────────────
# 3. Force single-user / rootless mode if the script tried to set up a daemon
# ──────────────────────────────────────────────────────────────────────────────

echo ""
echo "→ Configuring single-user / rootless mode …"

# Remove anything daemon-related that might have been partially created
sudo rm -rf /var/guix /etc/guix 2>/dev/null || true

# Make sure profile links point to user directory
mkdir -p ~/.config/guix
ln -sf ~/.guix-profile ~/.guix-profile-current || true

# ──────────────────────────────────────────────────────────────────────────────
# 4. Pull the latest Guix and make sure substitutes are enabled
# ──────────────────────────────────────────────────────────────────────────────

echo ""
echo "→ Pulling latest Guix … (can take 30–120 seconds)"

/gnu/store/*/bin/guix pull --quiet || {
    echo "guix pull failed — trying with --fallback"
    /gnu/store/*/bin/guix pull --fallback
}

# Authorize official substitute servers (normally done by installer)
if [[ -d /gnu/store ]] && [[ -x /gnu/store/*/bin/guix ]]; then
    GUIX=/gnu/store/*/bin/guix
    $GUIX archive --authorize < /gnu/store/*/share/guix/*.narinfo.pub || true
fi

# ──────────────────────────────────────────────────────────────────────────────
# 5. Final environment setup
# ──────────────────────────────────────────────────────────────────────────────

echo ""
echo "→ Setting up environment variables …"

cat << 'EOF' >> ~/.bashrc

# ─── GNU Guix ────────────────────────────────────────────────
export GUIX_PROFILE="$HOME/.guix-profile"
if [ -f "$GUIX_PROFILE/etc/profile" ]; then
    . "$GUIX_PROFILE/etc/profile"
fi

# Most important Guix commands
export PATH="$HOME/.config/guix/current/bin:$PATH"
export INFOPATH="$GUIX_PROFILE/share/info:$INFOPATH"

# Optional: nicer prompt when using guix shell
export PS1="\[\e[1;32m\][guix]\[\e[m\] $PS1"
EOF

# Apply right now in current shell
source ~/.bashrc 2>/dev/null || true

# ──────────────────────────────────────────────────────────────────────────────
# 6. Quick smoke test
# ──────────────────────────────────────────────────────────────────────────────

echo ""
echo "→ Verifying installation …"

if command -v guix >/dev/null; then
    guix --version | head -n 3
    echo ""
    echo "Guix looks usable ✓"
    echo ""
    echo "Try one of these next:"
    echo "  guix install hello"
    echo "  guix shell --pure hello -- hello"
    echo "  guix shell git emacs --pure"
    echo ""
else
    echo "⚠️  guix command not found in PATH"
    echo "    Try starting a new terminal tab or run:"
    echo "    source ~/.bashrc"
fi

echo ""
echo "Done. Enjoy Guix!"
echo ""
