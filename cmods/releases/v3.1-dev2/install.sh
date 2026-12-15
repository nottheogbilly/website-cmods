#!/bin/sh
# CMods Linux TUI installer
# Usage:
#   ./install.sh
#   ./install.sh --install [--game DIR]
#   ./install.sh -i /path/to/blocksC

set -eu

VERSION='v3.1-dev2'
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
INITIAL_ARG_COUNT=$#
GAME_DIR=''
FORCE_INSTALL=0
KEEP_PAYLOAD=0
PAYLOAD=''
PAYLOAD_URL='https://cmods.nottheogbilly.qzz.io/cmods/releases/v3.1-dev2/cmods'

usage() {
    cat <<EOF
CMods $VERSION Installer (Linux)

Usage:
  ./install.sh                     Interactive TUI
  ./install.sh -i [DIR]            Install immediately
  ./install.sh -install [DIR]      Install immediately
  ./install.sh --install [DIR]     Install immediately
  ./install.sh --game DIR --install
  ./install.sh --cli [DIR]

Options:
  -i, -install, --install  install without the TUI
  --game DIR               blocksC game directory
  --cli [DIR]              non-interactive command-line install
  --help, -h               show this help
  --version                show installer version
EOF
}

normalize_game_dir() {
    if command -v realpath >/dev/null 2>&1; then
        realpath "$1" 2>/dev/null || printf '%s' "$1"
    else
        case "$1" in
            /*) printf '%s' "$1" ;;
            *) printf '%s/%s' "$(pwd)" "$1" ;;
        esac
    fi
}

valid_game_dir() {
    [ -d "$1/assets" ] && [ -f "$1/blocksC" ]
}

find_payload() {
    if [ -n "${CMODS_PAYLOAD:-}" ] && [ -f "$CMODS_PAYLOAD" ]; then
        PAYLOAD=$CMODS_PAYLOAD
    elif [ -f "$SCRIPT_DIR/../dist/build/cmods" ]; then
        PAYLOAD=$SCRIPT_DIR/../dist/build/cmods
    elif [ -f "$SCRIPT_DIR/cmods" ]; then
        PAYLOAD=$SCRIPT_DIR/cmods
    elif [ -f "$SCRIPT_DIR/../build/cmods" ]; then
        PAYLOAD=$SCRIPT_DIR/../build/cmods
    elif [ -f "$SCRIPT_DIR/../../build/cmods" ]; then
        PAYLOAD=$SCRIPT_DIR/../../build/cmods
    else
        # This branch supports: curl -fsSL .../install.sh | sh
        # Download the matching CMods binary so a standalone remote script can install.
        PAYLOAD="${TMPDIR:-/tmp}/cmods-v3.1-dev2.$$"
        rm -f "$PAYLOAD"
        if command -v curl >/dev/null 2>&1; then
            curl -fsSL --retry 2 --connect-timeout 8 --max-time 180 -o "$PAYLOAD" "$PAYLOAD_URL" 2>/dev/null || PAYLOAD=''
        elif command -v wget >/dev/null 2>&1; then
            wget -q --tries=2 --timeout=20 -O "$PAYLOAD" "$PAYLOAD_URL" 2>/dev/null || PAYLOAD=''
        else
            PAYLOAD=''
        fi
        if [ -n "$PAYLOAD" ] && [ -s "$PAYLOAD" ]; then
            chmod 0755 "$PAYLOAD"
        else
            PAYLOAD=''
        fi
    fi
}

write_payload() {
    game=$1
    target=$game/cmods
    tmp=$target.tmp.$$

    cp "$PAYLOAD" "$tmp"
    chmod 0755 "$tmp"

    if [ -f "$target" ]; then
        rm -f "$target.old"
        mv -f "$target" "$target.old"
    fi

    if mv -f "$tmp" "$target"; then
        return 0
    fi

    if [ -f "$target.old" ]; then
        mv -f "$target.old" "$target"
    fi
    rm -f "$tmp"
    return 1
}

cli_install() {
    game=$(normalize_game_dir "${1:-$GAME_DIR}")
    [ -n "$game" ] || game=$(normalize_game_dir ".")

    if ! valid_game_dir "$game"; then
        printf 'CMods installer error: %s is not a blocksC v7 folder.\n' "$game" >&2
        printf 'Expected: %s/blocksC and %s/assets/\n' "$game" "$game" >&2
        return 1
    fi
    find_payload
    if [ -z "$PAYLOAD" ] || [ ! -f "$PAYLOAD" ]; then
        printf 'CMods installer error: cmods payload not found.\n' >&2
        return 1
    fi

    mkdir -p "$game/mods"
    if write_payload "$game"; then
        printf 'CMods %s installed successfully.\n' "$VERSION"
        printf 'Binary: %s/cmods\n' "$game"
        printf 'Mods:   %s/mods\n' "$game"
        printf 'Run:    %s/cmods\n' "$game"
        return 0
    fi

    printf 'CMods installer error: could not replace %s/cmods.\n' "$game" >&2
    return 1
}

select_folder() {
    if command -v zenity >/dev/null 2>&1; then
        zenity --file-selection --directory --title='CMods: select blocksC game folder' 2>/dev/null
    elif command -v kdialog >/dev/null 2>&1; then
        kdialog --getexistingdirectory "${1:-.}" --title 'CMods: select blocksC game folder' 2>/dev/null
    else
        return 1
    fi
}

prompt_folder() {
    default=$(normalize_game_dir "${1:-.}")
    printf '\nGame folder [%s]: ' "$default" >&2
    IFS= read -r entered || true
    if [ -n "${entered:-}" ]; then
        printf '%s' "$(normalize_game_dir "$entered")"
    else
        printf '%s' "$default"
    fi
}

show_tui() {
    game=$(normalize_game_dir "${GAME_DIR:-.}")

    while :; do
        clear 2>/dev/null || true
        cat <<EOF
╔══════════════════════════════════════════════════════════════╗
║                 CMods $VERSION Installer                     ║
╠══════════════════════════════════════════════════════════════╣
║  blocksC v7 Linux                                            ║
║                                                              ║
║  1) Browse for game folder                                   ║
║  2) Enter game folder manually                               ║
║  3) Install                                                  ║
║  4) Quit                                                     ║
╚══════════════════════════════════════════════════════════════╝
EOF
        printf '  Selected: %s\n\n' "$game"
        printf 'Choose [1-4]: '
        IFS= read -r choice || choice=4

        case "$choice" in
            1)
                picked=$(select_folder "$game" || true)
                if [ -n "$picked" ]; then game=$(normalize_game_dir "$picked"); fi
                ;;
            2)
                game=$(prompt_folder "$game")
                ;;
            3)
                printf '\nInstalling CMods into %s ...\n' "$game"
                if cli_install "$game"; then
                    printf '\nPress Enter to close... '
                    IFS= read -r _ || true
                    return 0
                fi
                printf '\nPress Enter to continue... '
                IFS= read -r _ || true
                ;;
            4|q|Q)
                return 1
                ;;
            *)
                printf '\nInvalid choice. Press Enter... '
                IFS= read -r _ || true
                ;;
        esac
    done
}

prompt_remote_game() {
    if [ ! -r /dev/tty ] || [ ! -w /dev/tty ]; then
        return 1
    fi

    while :; do
        clear 2>/dev/null >/dev/tty || true
        cat >/dev/tty <<EOF
╔══════════════════════════════════════════════════════╗
║            CMods v3.1-dev2 Linux Installer          ║
╠══════════════════════════════════════════════════════╣
║ Enter a directory where blocksC is:                 ║
║ Example: /home/user/blocksC                         ║
╚══════════════════════════════════════════════════════╝
EOF
        printf 'Enter a directory where blocksC is: ' >/dev/tty
        entered=
        IFS= read -r entered </dev/tty || return 1
        [ -n "$entered" ] || entered='.'
        game=$(normalize_game_dir "$entered")
        if valid_game_dir "$game"; then
            cli_install "$game" >/dev/tty 2>/dev/tty
            return $?
        fi
        printf '\nNo blocksC v7 folder found at: %s\n' "$game" >/dev/tty
        printf 'Expected: %s/blocksC and %s/assets/\n' "$game" "$game" >/dev/tty
        printf 'Press Enter to try again... ' >/dev/tty
        IFS= read -r _ </dev/tty || return 1
    done
}

# Parse arguments.
CLI_MODE=0
for arg in "$@"; do
    case "$arg" in
        -i|-install|--install)
            FORCE_INSTALL=1
            ;;
        --cli)
            CLI_MODE=1
            FORCE_INSTALL=1
            ;;
        --game)
            # handled below by two-pass parsing
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        --version)
            printf 'cmods-installer %s\n' "$VERSION"
            exit 0
            ;;
    esac
done

while [ "$#" -gt 0 ]; do
    case "$1" in
        --game)
            shift
            [ "$#" -gt 0 ] || { printf 'error: --game needs a directory\n' >&2; exit 2; }
            GAME_DIR=$(normalize_game_dir "$1")
            shift
            ;;
        -i|-install|--install|--cli|--help|-h|--version)
            shift
            ;;
        *)
            if [ -z "$GAME_DIR" ]; then
                GAME_DIR=$(normalize_game_dir "$1")
            fi
            shift
            ;;
    esac
done

if [ "$FORCE_INSTALL" -eq 1 ] || [ "$CLI_MODE" -eq 1 ]; then
    cli_install "${GAME_DIR:-.}"
else
    if [ "${INITIAL_ARG_COUNT:-0}" -eq 0 ] && [ -r /dev/tty ] && [ -w /dev/tty ]; then
        prompt_remote_game || exit 1
    elif [ -t 0 ] && [ -t 1 ]; then
        show_tui || exit 1
    else
        cli_install "${GAME_DIR:-.}"
    fi
fi
