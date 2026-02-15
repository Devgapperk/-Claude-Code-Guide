#!/bin/bash
# TeammateIdle hook — prevents teammate from going idle if they have uncommitted work.
# Exit 0 = allow idle. Exit 2 = keep working (stderr fed back to teammate).
# Receives JSON on stdin with teammate_name, team_name.

INPUT=$(cat)
TEAMMATE=$(echo "$INPUT" | jq -r '.teammate_name // "unknown"')

# Check for uncommitted changes
CHANGES=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')

if [ "$CHANGES" -gt 0 ]; then
  echo "You have ${CHANGES} uncommitted changes. Commit your work before stopping." >&2
  echo "Run: git add <files> && git commit -m 'description of changes'" >&2
  exit 2
fi

exit 0
