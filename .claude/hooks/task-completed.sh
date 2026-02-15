#!/bin/bash
# TaskCompleted hook — blocks task completion if tests fail.
# Exit 0 = allow completion. Exit 2 = block (stderr fed back to model).
# Receives JSON on stdin with task_id, task_subject, teammate_name, team_name.

INPUT=$(cat)
TASK_SUBJECT=$(echo "$INPUT" | jq -r '.task_subject // "unknown"')

# Only run tests if package.json exists (skip for non-code tasks)
if [ ! -f "package.json" ]; then
  exit 0
fi

# Run the test suite
TEST_OUTPUT=$(npm test 2>&1)
TEST_EXIT=$?

if [ $TEST_EXIT -ne 0 ]; then
  echo "Tests failing. Fix before completing task: ${TASK_SUBJECT}" >&2
  echo "" >&2
  echo "Test output:" >&2
  echo "$TEST_OUTPUT" | tail -20 >&2
  exit 2
fi

# Run type checking if tsconfig exists
if [ -f "tsconfig.json" ]; then
  TYPE_OUTPUT=$(npx tsc --noEmit 2>&1)
  TYPE_EXIT=$?

  if [ $TYPE_EXIT -ne 0 ]; then
    echo "TypeScript errors found. Fix before completing: ${TASK_SUBJECT}" >&2
    echo "" >&2
    echo "$TYPE_OUTPUT" | tail -15 >&2
    exit 2
  fi
fi

exit 0
