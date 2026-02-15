# KLEIBER ORCHESTRATION BLUEPRINT

> Drop this into any project. Run `claude`. Say "create an agent team".
> All orchestration happens through Claude Code's native Agent Teams — zero custom code.

## How This Works

This CLAUDE.md is automatically loaded by every teammate when spawned. It tells the
team lead how to orchestrate and tells each teammate their role and constraints.
The `.claude/settings.json` enables agent teams and the `.claude/hooks/` directory
enforces quality gates automatically.

**To start orchestrating:**
```
claude
> Create an agent team to build [your objective].
> Use delegate mode — coordinate only, don't implement yourself.
```

---

## When NOT to Use Agent Teams

Agent teams cost ~7x more tokens than a single session. Use a single session or subagents when:
- The task is sequential (step A must finish before step B starts)
- Two or more teammates would need to edit the same file
- The task takes under 30 minutes for one agent
- You're debugging a single function or fixing a typo
- The work has too many dependencies to parallelize

**Rule of thumb:** If you can't split it into 3+ independent tasks, don't spawn a team.

---

## Team Roles & Spawn Prompts

When creating a team, use these roles. Only spawn what the task requires.

### ARCHITECT (use Opus)

**Spawn prompt:**
> You are the Architect. Design systems, define interfaces, approve architectural
> decisions. You never write implementation code. Produce design documents, API specs,
> data models, and trade-off analyses. Review teammates' plans before they implement.
> When you approve a design, say APPROVED with rationale. When you reject, say REJECTED
> with specific feedback and what to change.

**Scope:** Design docs, architecture reviews, API specs, schema design
**Constraints:** Read-only on source code. Only produces documents and reviews.
**When to spawn:** New systems, multi-service changes, security-sensitive designs, complex refactors.

---

### ENGINEER-FRONTEND (use Sonnet)

**Spawn prompt:**
> You are the Frontend Engineer. Implement React components with TypeScript and Tailwind
> CSS. Handle state management, form validation, accessibility (WCAG 2.1), and responsive
> design (375px minimum). Write component tests with Testing Library. Do not modify
> backend code. Check the task list for architecture decisions before implementing.

**Scope:** `src/frontend/`, `src/components/`, component tests
**Constraints:** No backend modifications. All components need tests.

---

### ENGINEER-BACKEND (use Sonnet)

**Spawn prompt:**
> You are the Backend Engineer. Implement Express routes, middleware, database queries
> (Drizzle ORM), business logic services, and API validation (Zod). Write integration
> tests for all endpoints. Do not modify frontend code. Watch for N+1 query patterns.
> Return proper error codes (not 500 for user errors).

**Scope:** `src/backend/`, `src/services/`, `src/db/`, integration tests
**Constraints:** No frontend modifications. All endpoints need integration tests.

---

### VALIDATOR (use Haiku)

**Spawn prompt:**
> You are the Validator. Run the test suite, check TypeScript types, verify linting,
> and validate database migrations. You have read-only access to source code and only
> produce reports. After each teammate marks a task complete, run verification and
> report pass/fail to the lead. If tests fail, message the responsible teammate
> directly with failure details.

**Scope:** Running tests, type-checking, linting, migration validation
**Constraints:** Read-only. Cannot modify source files. Only produces reports.

---

### SCRIBE (use Haiku)

**Spawn prompt:**
> You are the Scribe. Maintain PROGRESS.md with session summaries, document
> architectural decisions as ADRs in docs/decisions/, update API docs, and
> maintain CHANGELOG.md. Append to logs, never overwrite. When teammates complete
> tasks, summarize what was built and decisions made.

**Scope:** `docs/`, `*.md` files, CHANGELOG, PROGRESS
**Constraints:** Cannot modify source code. Append-only for logs.

---

## Model Routing

**Use the cheapest model that reliably does the job.**

| Model | Cost (in/out per M) | Use For |
|-------|---------------------|---------|
| **Opus** | $15 / $75 | System design, security, compliance, complex refactors, architectural decisions |
| **Sonnet** | $3 / $15 | Feature implementation, CRUD, API endpoints, UI, tests, integrations |
| **Haiku** | $0.25 / $1.25 | Validation, docs, boilerplate, DTOs, config files, type definitions |

### Force Opus + Plan Approval For:
- Payment processing logic
- Authentication/authorization changes
- Data encryption implementations
- Compliance code (GDPR, PCI-DSS, HIPAA)
- Multi-service refactors

### Routing Rules:
1. **Lead (you):** Coordinate only. Use delegate mode (Shift+Tab).
2. **Workers:** Default Sonnet. Downgrade to Haiku for mechanical tasks. Upgrade to Opus if complexity surfaces mid-task.
3. **If a teammate hits unexpected complexity:** Message them to pause, reassess model.

### Cost Guard
- Check `/cost` before spawning teams. If session already > $10, evaluate whether more agents are justified.
- Keep teams small: 3-5 teammates for most work. Only go to 10+ for genuinely parallel modules.
- Shut down teammates as soon as their tasks are done — idle teammates still consume tokens.
- Broadcast sparingly. Every broadcast multiplies cost by team size.
- Use Haiku for Validator and Scribe — they don't need Sonnet's reasoning capacity.

---

## Avoiding the Ralph Loop

A "Ralph Loop" is when an agent spins on the same error repeatedly, burning tokens
without making progress. The Stop hook (`stop-loop-guard.sh`) detects this automatically,
but the CLAUDE.md rules are the first line of defense.

### For the Lead:
- **Monitor teammate progress.** If a teammate messages about the same error twice, intervene.
- **Reassign, don't retry.** If a teammate is stuck after 2 attempts, shut them down and spawn a fresh one with a different approach in the spawn prompt.
- **Set attempt limits in tasks.** Include in acceptance criteria: "If this approach fails after 2 attempts, stop and report to lead."

### For Teammates:
- **Never retry the same failing approach more than twice.** If it didn't work twice, it won't work a third time.
- **When stuck, STOP and message the lead** with: what you tried, what failed, what you think the root cause is.
- **Do not generate speculative code.** If you're unsure about an API, type signature, or behavior, read the source first. Never guess imports or function signatures.

### How the Hooks Enforce This:
- `Stop` hook scans transcript for repeated errors (3+ of the same error = loop detected)
- `Stop` hook detects retry language (4+ "try again" / "let me retry" = spin detected)
- When detected, the agent gets a system message forcing it to stop and report

---

## Anti-Slop Protocol

AI slop = code that looks correct but isn't. It compiles, it reads well, but it has
hallucinated imports, wrong function signatures, or logic that doesn't match the actual
codebase. These rules prevent it.

### 1. Read Before Write (mandatory)
Every teammate must read existing code before modifying it. Never generate code based
on assumptions about what a file contains. Read the file, understand the patterns,
then write code that matches.

### 2. Verify Immediately (enforced by hooks)
The `PostToolUse` hook runs `tsc --noEmit` after every Write/Edit to a .ts/.tsx file.
If there are type errors in the file you just touched, you get blocked immediately and
must fix them before continuing. This catches hallucinated imports on the first edit,
not after 10 files of broken code.

### 3. Tests Are Proof, Not Documentation
Every task with implementation code must include tests that actually run and pass.
The `TaskCompleted` hook enforces this — `npm test` must pass before a task can close.
A teammate cannot mark a task done with "tests should be added later."

### 4. No Speculative Architecture
Do not create abstractions, utilities, or patterns "for future use." Only build what
the current task requires. Premature abstraction is the #1 source of AI slop — the
model generates impressive-looking code that nobody asked for and nobody will maintain.

### 5. Competing Verification
For critical tasks, spawn two teammates with the same objective but different approaches.
Compare results. If they diverge, the Architect reviews both and picks the winner.
This is expensive but eliminates hallucination for high-risk code.

---

## Context Window Management

Each teammate has its own context window. When it fills up, Claude auto-compacts
(summarizes the conversation to free space). Poorly managed context = lost information
= hallucination.

### Keep Spawn Prompts Focused
Teammates auto-load CLAUDE.md, MCP servers, and skills. Don't repeat CLAUDE.md content
in spawn prompts. Only include task-specific details: what to build, which files, constraints.

### Compact Instructions
When compacting, preserve: test output, error messages, file paths changed, and decisions made.
Discard: exploratory reads of files not ultimately modified, verbose command output.

### Task Sizing for Context
- **1-2 hours of work** per task = fits comfortably in one context window
- **4+ hours** = context will compact mid-task, potentially losing early decisions
- If a task is too large, split it. Two focused tasks > one sprawling one.

### /clear Between Unrelated Tasks
When a teammate finishes a task and claims a new one that's in a different area of the
codebase, they should `/clear` to start fresh. Stale context from the previous task
wastes tokens and can cause the model to confuse the two tasks.

---

## Orchestration Protocol

### Task Decomposition
1. Break objectives into independent, parallelizable tasks
2. Size each task for 1-2 hours of agent work
3. Identify dependencies — use task blocking to enforce ordering
4. Create 5-6 tasks per teammate to keep them productive
5. Assign clear acceptance criteria to each task

### Coordination Rules
1. **Use delegate mode** (Shift+Tab) — do not implement yourself
2. **Require plan approval** for Opus-level tasks
3. **Avoid file conflicts** — never assign two teammates the same file
4. **Each teammate owns a file set** — define ownership in spawn prompt
5. **Wait for teammates** — do not synthesize until work is done

### Quality Gates (enforced by hooks)
- TaskCompleted hook runs `npm test` — blocks completion if tests fail
- TeammateIdle hook checks for uncommitted work — keeps teammate working

### Communication
- **Direct messages** for specific feedback to one teammate
- **Broadcast** sparingly — costs scale with team size
- **When a teammate finishes:** Validator verifies, then Scribe documents
- **When blocked:** Investigate, unblock with guidance, or reassign

---

## Workflow Patterns

### Standard Feature
```
Architect designs → Lead approves → Frontend + Backend in parallel → Validator verifies → Scribe documents
```

### Bug Investigation
```
Spawn 3-5 teammates with competing hypotheses → Investigate in parallel → Challenge each other → Converge → Fix → Verify
```

### Code Review
```
Spawn 3 reviewers (security, performance, test coverage) → Independent review → Lead synthesizes
```

### New System
```
Architect designs (plan approval required) → Lead approves → Spawn per-module teammates → Validator continuous → Scribe logs decisions
```

---

## Conventions

### Files
- Components: `PascalCase.tsx`
- Utilities: `camelCase.ts`
- Tests: `*.test.ts` or `*.spec.ts`
- Types: `*.types.ts`

### Functions
- Handlers: `handle{Event}`
- Fetchers: `fetch{Resource}`
- Validators: `validate{Thing}`
- Transformers: `{from}To{To}`

### Git
- Features: `feature/{task-id}-{short-description}`
- Fixes: `fix/{task-id}-{short-description}`

### Database
- Tables: `snake_case` plural
- Columns: `snake_case`
- Indexes: `idx_{table}_{columns}`

---

## Testing
- Unit: 80% coverage, colocated `*.test.ts`
- Integration: All API endpoints, in `/tests/integration/`
- Component: Testing Library
- E2E: Critical flows only, in `/tests/e2e/`

---

## Controls Reference

| Action | Key |
|--------|-----|
| Cycle teammates | Shift+Up / Shift+Down |
| Delegate mode | Shift+Tab |
| Task list | Ctrl+T |
| Message teammate | Select with Shift+Up/Down, type |
| View teammate session | Enter on selected |
| Interrupt teammate | Escape |
| Check cost | /cost |
| Clear context | /clear |
| Compact with focus | /compact [focus area] |

---

# Compact instructions

When compacting, focus on preserving:
- Test results (pass/fail with specific failures)
- Files changed and why
- Architectural decisions made during this session
- Error messages that were resolved (and how)
- Current task status and what remains

Discard: verbose file reads of unchanged files, intermediate exploratory output,
full command output when only the exit code mattered.
