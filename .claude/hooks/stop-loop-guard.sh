#!/bin/bash
# Stop hook — detects Ralph Loops (agent spinning on same error repeatedly).
# Exit 0 with decision:"block" = force agent to continue with new approach.
# Exit 0 without decision = allow agent to stop normally.
# Receives JSON on stdin with stop_hook_active, session_id, transcript_path.

INPUT=$(cat)
STOP_HOOK_ACTIVE=$(echo "$INPUT" | jq -r '.stop_hook_active // false')
TRANSCRIPT=$(echo "$INPUT" | jq -r '.transcript_path // ""')

# CRITICAL: If stop hook already fired once this turn, allow stop.
# This prevents infinite loops where the hook itself causes looping.
if [ "$STOP_HOOK_ACTIVE" = "true" ]; then
  exit 0
fi

# If no transcript available, allow stop
if [ -z "$TRANSCRIPT" ] || [ ! -f "$TRANSCRIPT" ]; then
  exit 0
fi

# Check for loop patterns in recent transcript:
# - Same error appearing 3+ times = agent is stuck
# - "trying again" / "let me retry" patterns = spinning
RECENT=$(tail -100 "$TRANSCRIPT" 2>/dev/null || echo "")

# Count repeated error patterns (same line appearing 3+ times)
REPEATED_ERRORS=$(echo "$RECENT" | grep -i "error\|failed\|cannot\|unable" | sort | uniq -c | sort -rn | head -1 | awk '{print $1}')

if [ -n "$REPEATED_ERRORS" ] && [ "$REPEATED_ERRORS" -ge 3 ]; then
  # Agent is looping on the same error — force it to stop and report
  # We ALLOW the stop here (don't block) so the agent pauses for human review
  # instead of continuing to burn tokens on the same broken approach.
  echo '{"systemMessage": "LOOP DETECTED: You hit the same error 3+ times. Stop retrying the same approach. Report what failed and what you tried to the lead, then move to the next task or ask for help."}'
  exit 0
fi

# Check for retry/spin language
RETRY_COUNT=$(echo "$RECENT" | grep -ci "try again\|retry\|let me try\|attempt\|trying a different")
if [ -n "$RETRY_COUNT" ] && [ "$RETRY_COUNT" -ge 4 ]; then
  echo '{"systemMessage": "SPIN DETECTED: You have retried 4+ times. This approach is not working. Stop, document what you tried in a message to the lead, and request a different strategy or reassignment."}'
  exit 0
fi

exit 0
