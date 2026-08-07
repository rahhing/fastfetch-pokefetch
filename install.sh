#!/usr/bin/env bash
set -e

get_sudo() {
    if [ "$(id -u)" -ne 0 ]; then
        if command -v sudo >/dev/null 2>&1; then
            echo "sudo"
        else
            echo ""
        fi
    else
        echo ""
    fi
}

SUDO=$(get_sudo)

detect_pkg_manager() {
    if command -v pacman >/dev/null 2>&1; then
        echo "pacman"
    elif command -v apt-get >/dev/null 2>&1; then
        echo "apt"
    elif command -v dnf >/dev/null 2>&1; then
        echo "dnf"
    elif command -v zypper >/dev/null 2>&1; then
        echo "zypper"
    elif command -v apk >/dev/null 2>&1; then
        echo "apk"
    elif command -v xbps-install >/dev/null 2>&1; then
        echo "xbps"
    elif command -v eopkg >/dev/null 2>&1; then
        echo "eopkg"
    elif command -v nix-env >/dev/null 2>&1; then
        echo "nix"
    else
        echo "unknown"
    fi
}

install_deps() {
    MISSING_DEPS=()
    command -v python3 >/dev/null 2>&1 || MISSING_DEPS+=("python3")
    command -v git >/dev/null 2>&1 || MISSING_DEPS+=("git")
    command -v fastfetch >/dev/null 2>&1 || MISSING_DEPS+=("fastfetch")

    if [ ${#MISSING_DEPS[@]} -eq 0 ]; then
        echo "All core dependencies (python3, git, fastfetch) are already installed."
        return 0
    fi

    PKG_MGR=$(detect_pkg_manager)
    echo "Detected package manager: $PKG_MGR"
    echo "Installing missing dependencies: ${MISSING_DEPS[*]}"

    case "$PKG_MGR" in
        pacman)
            $SUDO pacman -Sy --needed --noconfirm python git fastfetch 2>/dev/null || true
            ;;
        apt)
            $SUDO apt-get update -y || true
            $SUDO apt-get install -y python3 git fastfetch 2>/dev/null || true
            ;;
        dnf)
            $SUDO dnf install -y python3 git fastfetch 2>/dev/null || true
            ;;
        zypper)
            $SUDO zypper install -y python3 git fastfetch 2>/dev/null || true
            ;;
        apk)
            $SUDO apk add python3 git fastfetch 2>/dev/null || true
            ;;
        xbps)
            $SUDO xbps-install -Sy python3 git fastfetch 2>/dev/null || true
            ;;
        eopkg)
            $SUDO eopkg it -y python3 git fastfetch 2>/dev/null || true
            ;;
        nix)
            nix-env -iA nixpkgs.python3 nixpkgs.git nixpkgs.fastfetch 2>/dev/null || true
            ;;
        *)
            echo "Warning: Package manager not recognized. Please install: ${MISSING_DEPS[*]}"
            ;;
    esac
}

install_pokemon_colorscripts() {
    if command -v pokemon-colorscripts >/dev/null 2>&1; then
        echo "pokemon-colorscripts is already installed."
        return 0
    fi

    if command -v pacman >/dev/null 2>&1; then
        if [ "$(id -u)" -eq 0 ]; then
            pacman -S --noconfirm pokemon-colorscripts-git 2>/dev/null && return 0
        fi
        if command -v paru >/dev/null 2>&1; then
            paru -S --noconfirm pokemon-colorscripts-git 2>/dev/null && return 0
        elif command -v yay >/dev/null 2>&1; then
            yay -S --noconfirm pokemon-colorscripts-git 2>/dev/null && return 0
        fi
    fi

    echo "Installing pokemon-colorscripts from source..."
    TMP_DIR=$(mktemp -d)
    git clone https://gitlab.com/phoneybadger/pokemon-colorscripts.git "$TMP_DIR/pokemon-colorscripts"
    cd "$TMP_DIR/pokemon-colorscripts"
    if [ "$(id -u)" -eq 0 ]; then
        ./install.sh
    elif [ -n "$SUDO" ]; then
        $SUDO ./install.sh
    else
        ./install.sh
    fi
    cd - >/dev/null
    rm -rf "$TMP_DIR"
}

setup_pokefetch() {
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    
    mkdir -p "$HOME/.local/bin"
    cp "$SCRIPT_DIR/pokefetch.py" "$HOME/.local/bin/pokefetch"
    chmod +x "$HOME/.local/bin/pokefetch"
    TARGET_BIN="$HOME/.local/bin/pokefetch"

    if [ -w "/usr/local/bin" ]; then
        cp "$SCRIPT_DIR/pokefetch.py" /usr/local/bin/pokefetch 2>/dev/null || true
        chmod +x /usr/local/bin/pokefetch 2>/dev/null || true
        [ -x "/usr/local/bin/pokefetch" ] && TARGET_BIN="/usr/local/bin/pokefetch"
    fi

    echo "Installed pokefetch binary to $TARGET_BIN"

    ALIAS_CMD="alias fastfetch='$TARGET_BIN'"

    for RC in "$HOME/.bashrc" "$HOME/.zshrc"; do
        if [ -f "$RC" ]; then
            if ! grep -q "alias fastfetch=" "$RC"; then
                echo "" >> "$RC"
                echo "$ALIAS_CMD" >> "$RC"
            else
                sed -i 's|alias fastfetch=.*|'"$ALIAS_CMD"'|g' "$RC"
            fi
        fi
    done

    FISH_CONF="$HOME/.config/fish/config.fish"
    if [ -f "$FISH_CONF" ] || command -v fish >/dev/null 2>&1; then
        mkdir -p "$HOME/.config/fish"
        touch "$FISH_CONF"
        if ! grep -q "fish_add_path.*\.local/bin" "$FISH_CONF"; then
            sed -i '1s|^|fish_add_path ~/.local/bin\n|' "$FISH_CONF"
        fi
        if ! grep -q "alias fastfetch=" "$FISH_CONF"; then
            echo "" >> "$FISH_CONF"
            echo "$ALIAS_CMD" >> "$FISH_CONF"
        else
            sed -i 's|alias fastfetch=.*|'"$ALIAS_CMD"'|g' "$FISH_CONF"
        fi
    fi
}

echo "=== Installing Pokefetch ==="
install_deps
install_pokemon_colorscripts
setup_pokefetch
echo "=== Installation Complete! ==="
echo "Run 'pokefetch' or 'fastfetch' in your terminal."
