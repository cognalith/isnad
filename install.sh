#!/bin/bash
set -e

# Isnad Chain Installer — Agent Skill Security Framework
# Cognalith Inc.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$HOME/.claude/skills/isnad"
SKILL_SOURCE="$SCRIPT_DIR/SKILL.md"

# Colors (with fallback for non-color terminals)
if [ -t 1 ] && command -v tput &>/dev/null && [ "$(tput colors 2>/dev/null)" -ge 8 ]; then
    GREEN=$(tput setaf 2)
    YELLOW=$(tput setaf 3)
    CYAN=$(tput setaf 6)
    BOLD=$(tput bold)
    RESET=$(tput sgr0)
else
    GREEN="" YELLOW="" CYAN="" BOLD="" RESET=""
fi

usage() {
    echo "${BOLD}Isnad Chain Installer${RESET} — Agent Skill Security Framework"
    echo ""
    echo "${BOLD}Usage:${RESET}"
    echo "  ./install.sh              Install the Isnad security skill to ~/.claude/skills/isnad/"
    echo "  ./install.sh --uninstall  Remove the Isnad skill from ~/.claude/skills/"
    echo "  ./install.sh --help       Show this help message"
    echo ""
    echo "${BOLD}After installation:${RESET}"
    echo "  /audit-skill [path]       Audit a skill before installation"
    echo "  /permissions generate     Generate permissions.json for a skill"
    echo "  /permissions validate     Validate an existing permissions.json"
    echo "  /isnad chain [skill]      View the Isnad chain for a skill"
    echo "  /isnad respond            Incident response for a compromised skill"
}

install_skill() {
    echo "${CYAN}Installing Isnad Chain security skill...${RESET}"

    if [ ! -f "$SKILL_SOURCE" ]; then
        echo "${YELLOW}Error: SKILL.md not found at $SKILL_SOURCE${RESET}"
        exit 1
    fi

    mkdir -p "$SKILL_DIR"
    cp "$SKILL_SOURCE" "$SKILL_DIR/SKILL.md"

    echo "${GREEN}Skill installed to $SKILL_DIR/SKILL.md${RESET}"
    echo ""
    echo "Available commands:"
    echo "  ${BOLD}/audit-skill${RESET}       Audit a skill before installation"
    echo "  ${BOLD}/permissions${RESET}       Generate or validate permissions.json"
    echo "  ${BOLD}/isnad${RESET}             View Isnad chains or run incident response"
}

uninstall() {
    echo "${CYAN}Uninstalling Isnad Chain skill...${RESET}"

    if [ -d "$SKILL_DIR" ]; then
        rm -rf "$SKILL_DIR"
        echo "${GREEN}Removed $SKILL_DIR${RESET}"
    else
        echo "${YELLOW}Isnad skill not found at $SKILL_DIR — nothing to remove.${RESET}"
    fi
}

# Parse arguments
case "${1:-}" in
    --help|-h)
        usage
        ;;
    --uninstall)
        uninstall
        ;;
    "")
        install_skill
        ;;
    *)
        echo "${YELLOW}Unknown option: $1${RESET}"
        echo ""
        usage
        exit 1
        ;;
esac
