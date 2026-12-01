#!/usr/bin/env bash

set -e

REPO="rajawatsid/sudoku_bashed"
BRANCH="main"
INSTALL_DIR="$HOME/.local/bin"
INSTALL_FILE="$INSTALL_DIR/bashdoku"

RAW_URL="https://raw.githubusercontent.com/$REPO/$BRANCH/bashdoku.sh"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RESET='\033[0m'

clear

printf "${GREEN}"

while IFS= read -r line; do
    printf '%s\n' "$line"
    sleep 0.035
done << "EOF"
 ____      __       ______  _    _  _____      ___    _   __ _    _           _______  __     _   ______  _________   __      _      _      _____  ____
|  _ \    /  \     /  ____|| |  | ||  __ \    /   \  | | / /| |  | |         |__   __||  \   | | /  ____||___   ___| /  \    | |    | |    |  ___||  _ \
| |_) )  / /\ \   |  /___  | |__| || |  \ \  /  ^  \ | |/ / | |  | |            | |   | |\\  | ||  /___      | |    / /\ \   | |    | |    | |__  |    /
|  _ <  / /__\ \   \___  \ |  __  || |   | ||  | |  ||   \  | |  | |            | |   | | \\ | | \___  \     | |   / /__\ \  | |    | |    | ___| | |\ \
| |_) )/  ____  \  ____/  || |  | || |__/ /  \  v  / | |\ \ | \__/ |          __| |__ | |  \\| | ____/  |    | |  /  ____  \ | |___ | |___ | |___ | | \ \
|____//__/    \__\|______/ |_|  |_||_____/    \___/  |_| \_\ \____/          |_______||_|   \__||______/     |_| /__/    \__\|_____||_____||_____||_|  \_\
EOF

printf "${RESET}\n"

if ! command -v curl >/dev/null 2>&1; then
    printf "${RED}Error: curl is required to install Bashdoku.${RESET}\n"
    exit 1
fi

printf "${YELLOW}[1/4] Creating installation directory...${RESET}\n"

mkdir -p "$INSTALL_DIR"

printf "${YELLOW}[2/4] Downloading Bashdoku...${RESET}\n"

TEMP_FILE=$(mktemp "${TMPDIR:-/tmp}/bashdoku.XXXXXX")
trap 'rm -f "$TEMP_FILE"' EXIT

if ! curl -fsSL "$RAW_URL" -o "$TEMP_FILE"; then
    printf "${RED}Failed to download Bashdoku.${RESET}\n"
    exit 1
fi

if ! head -n 1 "$TEMP_FILE" | grep -q 'bash'; then
    printf "${RED}Downloaded file does not look like a Bash script.${RESET}\n"
    exit 1
fi

printf "${YELLOW}[3/4] Installing Bashdoku...${RESET}\n"

install -m 755 "$TEMP_FILE" "$INSTALL_FILE"

printf "${YELLOW}[4/4] Configuring PATH...${RESET}\n"

SHELL_NAME=$(basename "${SHELL:-bash}")

case "$SHELL_NAME" in
    zsh)
        SHELL_CONFIG="$HOME/.zshrc"
        ;;
    bash)
        if [[ "$(uname -s)" == "Darwin" ]]; then
            SHELL_CONFIG="$HOME/.bash_profile"
        else
            SHELL_CONFIG="$HOME/.bashrc"
        fi
        ;;
    *)
        SHELL_CONFIG="$HOME/.profile"
        ;;
esac

PATH_LINE='export PATH="$HOME/.local/bin:$PATH"'

if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
    if ! grep -Fqx "$PATH_LINE" "$SHELL_CONFIG" 2>/dev/null; then
        echo >> "$SHELL_CONFIG"
        echo "$PATH_LINE" >> "$SHELL_CONFIG"
    fi
fi

echo
printf "${GREEN}"

while IFS= read -r line; do
    printf '%s\n' "$line"
    sleep 0.035
done << "EOF"
 Bashdoku has been installed
EOF

printf "${RESET}"

echo "Installation location: $INSTALL_FILE"
echo "Shell configuration:   $SHELL_CONFIG"
echo
echo "To start playing, open a new terminal"
echo "and run:"
echo
printf "${CYAN}bashdoku${RESET}\n"
echo
echo "Tis done!"
echo