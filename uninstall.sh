#!/usr/bin/env bash
set -e

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
    if command -v sudo >/dev/null 2>&1; then
        SUDO="sudo"
    fi
fi

echo "=== Uninstalling Pokefetch ==="

if [ -f "/usr/local/bin/pokefetch" ]; then
    $SUDO rm -f /usr/local/bin/pokefetch
    echo "Removed /usr/local/bin/pokefetch"
fi

if [ -f "$HOME/.local/bin/pokefetch" ]; then
    rm -f "$HOME/.local/bin/pokefetch"
    echo "Removed $HOME/.local/bin/pokefetch"
fi

for RC in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.config/fish/config.fish"; do
    if [ -f "$RC" ]; then
        sed -i '/alias fastfetch=/d' "$RC"
        echo "Cleaned alias from $RC"
    fi
done

echo "=== Uninstallation Complete ==="
