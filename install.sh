#!/bin/bash
# Outlook Calendar Skill Installer for Claude Code

set -e

# Default to user's home directory, or use provided path
TARGET_BASE="${1:-$HOME}"
TARGET_DIR="$TARGET_BASE/.claude/skills"

echo "Installing Outlook Calendar Skill..."
echo "Target: $TARGET_DIR/outlook-calendar"

# Create target directory
mkdir -p "$TARGET_DIR"

# Copy skill files
cp -r "$(dirname "$0")/outlook-calendar" "$TARGET_DIR/"

echo "Done!"
echo ""
echo "Next step: Edit $TARGET_DIR/outlook-calendar/SKILL.md"
echo "           Replace <YOUR_ICS_URL_HERE> with your Outlook ICS URL"
