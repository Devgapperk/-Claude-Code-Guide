#!/bin/bash
# PostToolUse hook for Write|Edit — runs type-check after every file change.
# Catches hallucinated imports, wrong function signatures, and type errors
# immediately instead of letting slop accumulate across multiple edits.
# Receives JSON on stdin with tool_name, tool_input, tool_response.

INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // ""')

# Only check TypeScript/JavaScript files
case "$FILE_PATH" in
  *.ts|*.tsx|*.js|*.jsx) ;;
  *) exit 0 ;;
esac

# Only run if tsconfig exists
if [ ! -f "tsconfig.json" ]; then
  exit 0
fi

# Quick type-check — catch hallucinated imports and wrong signatures immediately
TYPE_OUTPUT=$(npx tsc --noEmit 2>&1)
TYPE_EXIT=$?

if [ $TYPE_EXIT -ne 0 ]; then
  # Count errors in the file we just edited
  FILE_ERRORS=$(echo "$TYPE_OUTPUT" | grep -c "$FILE_PATH" 2>/dev/null || echo "0")

  if [ "$FILE_ERRORS" -gt 0 ]; then
    # Feed errors back to Claude so it fixes them NOW, not 5 edits later
    RELEVANT_ERRORS=$(echo "$TYPE_OUTPUT" | grep "$FILE_PATH" | head -10)
    jq -n --arg errors "$RELEVANT_ERRORS" --arg file "$FILE_PATH" '{
      decision: "block",
      reason: ("TypeScript errors in " + $file + ". Fix before continuing:\n" + $errors)
    }'
    exit 0
  fi
fi

exit 0
