#!/usr/bin/env bash
# ============================================================================
# install.sh — T2 16-inch MacBook Pro EasyEffects Preset Installer
#
# Installs EasyEffects + LV2 plugins, copies the t2-16inch preset,
# and configures automatic loading on system startup.
#
# Supported distros: Arch Linux, Fedora/RHEL, Debian/Ubuntu
#
# Usage:
#   ./install.sh                  Full install (deps + preset + autoload)
#   ./install.sh --no-deps        Skip dependency installation
#   ./install.sh --no-autoload    Skip autoloading configuration
# ============================================================================

set -euo pipefail

# ── Paths ──────────────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRESET_SRC="$SCRIPT_DIR/t2-16inch.json"
PRESET_ID="t2-16inch"

EE_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}/easyeffects"
EE_OUTPUT_DIR="$EE_CONFIG_HOME/output"
EE_AUTOLOAD_DIR="$EE_CONFIG_HOME/autoloading"
AUTOLOAD_FILE="$EE_AUTOLOAD_DIR/output.json"

# ── Flag defaults ──────────────────────────────────────────────────────────────
SKIP_DEPS=0
SKIP_AUTOLOAD=0

# ── Terminal styling ───────────────────────────────────────────────────────────
declare -r BOLD='\033[1m' GREEN='\033[0;32m' YELLOW='\033[1;33m' RED='\033[0;31m' NC='\033[0m'
say()      { echo -e "${BOLD}[*]${NC}  $*"; }
ok()       { echo -e "${GREEN}[✓]${NC}  $*"; }
warn()     { echo -e "${YELLOW}[!]${NC}  $*"; }
abort()    { echo -e "${RED}[✗]${NC}  $*" >&2; exit 1; }

# ── Parse flags ────────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
    case "$1" in
        --no-deps)     SKIP_DEPS=1      ;;
        --no-autoload) SKIP_AUTOLOAD=1  ;;
        -h|--help)
            echo "Usage: $0 [--no-deps] [--no-autoload]"
            echo ""
            echo "  --no-deps      Skip dependency installation"
            echo "  --no-autoload  Skip EasyEffects autoloading setup"
            exit 0
            ;;
        *) abort "Unknown flag: $1 (use --help)" ;;
    esac
    shift
done

# ── Distribution detection ─────────────────────────────────────────────────────
detect_distro() {
    if   command -v pacman &>/dev/null; then echo "arch"
    elif command -v dnf    &>/dev/null; then echo "fedora"
    elif command -v apt    &>/dev/null; then echo "debian"
    else echo "unknown"
    fi
}

# ── Package installation ───────────────────────────────────────────────────────
install_packages() {
    local distro="$1"
    say "Installing packages for $distro..."

    case "$distro" in
        arch)   sudo pacman -S --needed --noconfirm easyeffects lsp-plugins calf ;;
        fedora) sudo dnf install -y easyeffects lsp-plugins calf ;;
        debian) sudo apt update -qq && sudo apt install -y easyeffects lsp-plugins-lv2 calf-plugins ;;
    esac
}

# ── LV2 plugin verification ────────────────────────────────────────────────────
verify_plugins() {
    local found=0 missing=()

    for base in /usr/lib/lv2 /usr/local/lib/lv2 "$HOME/.lv2"; do
        [[ -d "$base/lsp-plugins.lv2" ]] && found=$((found + 1))
        [[ -d "$base/calf.lv2"        ]] && found=$((found + 1))
    done

    if [[ "$found" -lt 2 ]]; then
        [[ ! -d /usr/lib/lv2/lsp-plugins.lv2 ]]   && missing+=("lsp-plugins")
        [[ ! -d /usr/lib/lv2/calf.lv2 ]]           && missing+=("calf")
        warn "Some LV2 plugins missing: ${missing[*]}"
        warn "EasyEffects may not apply all effects until these are installed."
    else
        ok "LSP + CALF LV2 plugins detected"
    fi
}

# ── Preset installation ────────────────────────────────────────────────────────
install_preset() {
    [[ -f "$PRESET_SRC" ]] || abort "Preset file not found: $PRESET_SRC"

    mkdir -p "$EE_OUTPUT_DIR"
    cp "$PRESET_SRC" "$EE_OUTPUT_DIR/$PRESET_ID.json"
    ok "Preset installed → $EE_OUTPUT_DIR/$PRESET_ID.json"
}

# ── T2 audio sink detection ────────────────────────────────────────────────────
locate_t2_sink() {
    command -v pactl &>/dev/null || {
        warn "pactl not available; skipping sink detection"
        return 1
    }

    local sink
    sink=$(pactl list sinks 2>/dev/null \
        | awk '/^\s*Name:/{name=$2} /Apple (Audio Device|T2)/{print name; exit}')

    if [[ -z "$sink" ]]; then
        warn "No Apple T2 audio sink found. Is the t2linux driver active?"
        return 1
    fi

    echo "$sink"
}

# ── Autoloading setup ──────────────────────────────────────────────────────────
configure_autoload() {
    local sink_name="$1"

    mkdir -p "$EE_AUTOLOAD_DIR"

    # Build autoloading JSON — merge with existing entries if file exists
    if [[ -f "$AUTOLOAD_FILE" ]] && command -v python3 &>/dev/null; then
        python3 -c "
import json, sys
data = json.load(open('$AUTOLOAD_FILE'))
data = [e for e in data if e.get('preset-name') != '$PRESET_ID']
data.append({
    'device': '$sink_name',
    'device-description': 'Apple Audio Device Speakers',
    'preset-name': '$PRESET_ID'
})
print(json.dumps(data, indent=2))
" > "$AUTOLOAD_FILE" 2>/dev/null || {
            warn "Could not merge autoloading config; writing fresh"
            write_autoload "$sink_name"
        }
    else
        write_autoload "$sink_name"
    fi

    ok "Autoloading configured: $sink_name → $PRESET_ID"
}

write_autoload() {
    local sink="$1"
    cat > "$AUTOLOAD_FILE" <<JSON
[
  {
    "device": "$sink",
    "device-description": "Apple Audio Device Speakers",
    "preset-name": "$PRESET_ID"
  }
]
JSON
}

# ── Main ───────────────────────────────────────────────────────────────────────
main() {
    echo ""
    echo -e "${BOLD}  T2 16-inch MacBook Pro — EasyEffects Preset Installer${NC}"
    echo "  ─────────────────────────────────────────────────────"
    echo ""

    # 1. Dependencies
    if [[ "$SKIP_DEPS" -eq 1 ]]; then
        warn "Skipping dependency installation (--no-deps)"
    else
        local distro
        distro=$(detect_distro)
        [[ "$distro" == "unknown" ]] && abort "Cannot detect package manager. Install deps manually or use --no-deps."
        say "Detected distribution: $distro"
        install_packages "$distro" || warn "Package installation may have failed. Retry manually if EasyEffects is missing."
    fi

    verify_plugins
    install_preset

    # 2. Autoloading
    if [[ "$SKIP_AUTOLOAD" -eq 1 ]]; then
        warn "Skipping autoloading setup (--no-autoload)"
    else
        local t2_sink
        if t2_sink=$(locate_t2_sink); then
            configure_autoload "$t2_sink"
        else
            warn "T2 sink not found. Set up autoloading manually in EasyEffects."
        fi
    fi

    # 3. Done
    echo ""
    echo "  ─────────────────────────────────────────────────────"
    echo -e "  ${GREEN}${BOLD}Ready!${NC}"
    echo ""
    echo "  Next steps:"
    echo "    1. Open EasyEffects"
    echo "    2. Verify '$PRESET_ID' appears in Output presets"
    echo "    3. Pipewire → Presets Autoloading → confirm the entry"
    echo "    4. Preferences → Enable 'Launch Service at System Startup'"
    echo ""
    echo "  Optional: run ./fix-t2-stereo.sh to fix channel routing"
    echo ""
}

main "$@"
