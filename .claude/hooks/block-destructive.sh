#!/bin/bash
# PreToolUse hook for Bash — blocks destructive commands.
# Exit 0 with JSON = allow/deny decision. Matcher: "Bash".
# Receives JSON on stdin with tool_name, tool_input.command.

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')

# Block rm -rf
if echo "$COMMAND" | grep -q 'rm -rf'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "Destructive command (rm -rf) blocked by orchestration hook"
    }
  }'
  exit 0
fi

# Block force push
if echo "$COMMAND" | grep -qE 'git push.*(-f|--force)'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "Force push blocked by orchestration hook"
    }
  }'
  exit 0
fi

# Block dropping tables
if echo "$COMMAND" | grep -qi 'drop table'; then
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "DROP TABLE blocked by orchestration hook"
    }
  }'
  exit 0
fi

exit 0
