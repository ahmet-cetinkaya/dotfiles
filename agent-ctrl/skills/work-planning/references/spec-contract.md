# Spec Contract

A spec records **what** the system must do and **why**, never how. It is the upstream artifact of a plan: `/ac:spec` writes it, the user approves it, and `/ac:plan` derives tasks from it. Technology, file layout, and implementation choices belong in the plan.

## Layout

```
specs/<capability>/SPEC.md              # living spec: current truth for one capability
specs/changes/<NNNN>-<slug>/SPEC.md     # change spec: one new feature or one delta
specs/changes/<NNNN>-<slug>/checklists/ # requirements.md quality record and optional domain checklists
specs/changes/<NNNN>-<slug>/{research.md,data-model.md,contracts/}  # design, written by /ac:plan when needed
specs/changes/archive/<NNNN>-<slug>/    # shipped changes, immutable once merged
specs/changes/parked/<NNNN>-<slug>/     # parked changes, not in flight
```

All spec artifacts live under `specs/` at the project root; only work items live under `.agents/work/`.

- `<capability>` is a short kebab-case domain name (`auth`, `billing`, `export`). `changes` is reserved and cannot be a capability name. A brand-new capability is created by the first change that ships to it.
- `<NNNN>` is a four-digit sequence: the highest number found under `specs/changes/` (including `archive/` and `parked/`) plus one. Never reuse a number. When `/ac:pr` finds the number already taken on the base branch, the change takes the next free number before its first merge, the one time a number changes: rename the directory and rewrite every reference to the old number (the plan's `spec:`, qualified IDs in the living spec, other change specs, and the Traceability table, and the History line).
- Spec directories stay outside `.agents/work/`; `/ac:run` selects plans by globbing `.agents/work/*/plan.md`.
- The design files beside a spec are the plan's, not the spec's; [design artifacts](design-artifacts.md) defines when each is written.

## Frontmatter

```yaml
---
status: draft
shape: full # full | small; see Small change spec
capability: <capability>
supersedes: # optional: <NNNN>/FR-### entries this change replaces
approved_by: # written on approval
approved_at: # written on approval: <YYYY-MM-DD>
parked: # only while parked: <YYYY-MM-DD> — <reason>
---
```

A missing `shape:` means `full`, so existing specs need no change.

A recorded `specs/changes/<NNNN>-<slug>/` path that no longer exists resolves to `specs/changes/archive/<NNNN>-<slug>/` or `specs/changes/parked/<NNNN>-<slug>/`; the ship, park, and unpark moves never rewrite a recorded path. A spec does not record its plan: its **linked plan** is the plan whose `spec:` names this change. A `plan:` field left in an older spec is ignored.

Lifecycle values are `draft`, `approved`, `in_progress`, `shipped`, and `parked`. `status` holds exactly one of these values; a note such as "post-MVP" goes in the body, never in the field.

- `/ac:spec` writes and revises `draft`.
- Only explicit user approval changes `draft → approved`. On that message the main session, never a subagent, writes `status: approved`, `approved_at`, and `approved_by`: the approver the message names (for example "god for the owner"), otherwise the repository's `git config user.name`. An approved spec without these fields is confirmed with the user before it is planned or run, and the fields are then written; existing specs are not migrated. Approval covers the intent, not the risky operations a later plan may propose.
- The session running `/ac:run` changes `approved → in_progress` when the linked plan starts, and `in_progress → shipped` only in the ship step, after the rest of the plan's final verification passes.
- A `shipped` change is merged into its living spec and moved under `archive/` by the [ship step](#ship-step). A change is **merged** when the PR that delivers it to the final target has merged: the work item's PR, or under phased delivery the final umbrella PR, whose head is the umbrella branch the work item records. Find it with `gh pr list --head '<branch>' --base '<target>' --author '@me' --state merged --json number,mergedAt`, where `<target>` is the final target (the repository's default branch unless the plan names another), both names checked and quoted as in the archive sweep. Count only a PR whose `mergedAt` is later than the work item's `started_at`, because an earlier PR from a reused branch name predates this work; the archive sweep compares `updated_at` instead, because it also requires that nothing was written after the merge. An empty result means not merged; ask the user only when `gh` is unavailable or the work item has no `branch`.
- Until it has merged, a shipped change can be **reopened**: when `/ac:verify` records a `missing` or `partial` gap, or the user routes a `contradicts` gap or a review or PR finding to its plan, the session running `/ac:run` sets `shipped → in_progress` and moves the directory back to `specs/changes/<NNNN>-<slug>/`; the plan reopens per the [plan contract](plan-contract.md). If that directory already exists, the session resumes it and never overwrites it. A reopen is refused while another shipped change on the same branch modifies this change's IDs.
- Archived specs are immutable once merged: new behavior is a new change (`/ac:spec`), and a defect goes to `/ac:fix`.
- Only the user's decision parks a change: set `status: parked`, fill `parked:`, and move the directory to `specs/changes/parked/`. A parked change is never planned or run: parking it sets every linked plan that is not `completed` to `blocked`, with the park as the blocker. Unparking is also the user's decision: move the directory back, clear `parked:`, and set `draft`, so the user approves it again.

## Change spec body

A `shape: full` spec has every section below. A `shape: small` spec has fewer; see [Small change spec](#small-change-spec).

1. **Intent** — the outcome and the reason, in the user's language, three to five sentences.
2. **User stories** — `### US<n> — <title> (Priority: P<n>)`. Each story says why it has that priority, names its independent test (how it could be demonstrated alone), and lists its Given/When/Then scenarios. P1 is the smallest slice that delivers value on its own.
3. **Requirements** — `FR-###` in EARS form (see below). Every requirement must be testable, technology-agnostic, and traceable to a story.
4. **User experience** — always present. Either the single line `none — no user interface`, or: the flow, every visible state (success, empty, loading, error, unauthorized), a link to a fixed version of the design when one exists, and the accessibility expectations. Every listed state is covered by a scenario or an `FR-###`. Never invent visuals; a design link that points at a version still changing is not fixed. A design change after approval is a spec change, not a silent update.
5. **Key entities** — only when the change involves data: each entity, what it represents, its key attributes, identity, and relationships, without storage or schema detail.
6. **Success criteria** — `SC-###`: measurable outcomes an observer can confirm without reading the code.
7. **Edge cases** — empty, invalid, boundary, concurrent, unauthorized, and failure inputs, each with the required behavior.
8. **Assumptions** — defaults adopted instead of asking, so the user can correct them.
9. **Out of scope** — what this change deliberately does not do, plus the record of a declined split (see Size).
10. **Clarifications** — `### Session <YYYY-MM-DD>` with `- Q: … → A: …` lines, appended by later `/ac:spec` runs.
11. **Deviations** — appended by the session running `/ac:run` when implementation cannot follow the spec as written: what deviated, why, and the user's decision. Empty until execution.

When the change alters an existing capability, section 3 is split into delta blocks that reference the living spec:

- `### ADDED` — new requirements.
- `### MODIFIED` — the complete revised text of an existing requirement, keeping its [qualified ID](#requirement-ids).
- `### REMOVED` — the qualified ID and a one-line reason.
- `### PRESERVED` — `PB-<n>` statements naming behavior that must keep working after the change. At least two; they become regression criteria.

## Size

One change spec covers one user capability that fits in a single plan. When the intent spans more than one capability, or the spec needs more than ten `FR-###` entries, recommend a split: name each resulting change spec and the order to ship them. When the user keeps it whole, record that under Out of scope as `Split: proposed <spec names>; kept as one — <reason>`.

## Small change spec

A change may use `shape: small` when it has one user story, at most three `FR-###` entries, no Key entities, and no new user-interface state. Its body keeps only Intent (one to three sentences), Requirements (with the delta blocks and at least two `PRESERVED` statements when it alters a capability), Success criteria, the Edge cases that apply, and Out of scope; Assumptions, Clarifications, and Deviations appear only when they have entries. Each `FR-###` traces to the Intent instead of a user story. A small spec that grows past these limits becomes `shape: full` before approval.

## Descoping

After approval, a requirement, success criterion, or preserved behavior is never deleted. Descope it only with the user's decision: strike the entry through and append where it went, then record the decision under Deviations.

```markdown
- ~~**FR-004**: WHEN … THE SYSTEM SHALL …~~ → moved to `0012-bulk-export`
- ~~**SC-002**: …~~ → dropped: <reason>
```

A struck-through entry keeps its row in traceability and evidence tables, which cite the move instead of evidence. A security, privacy, or authorization entry cannot be dropped, only moved to another change spec.

## Requirement format

Use EARS patterns with `SHALL`:

| Pattern           | Form                                                     |
| ----------------- | -------------------------------------------------------- |
| Ubiquitous        | `THE SYSTEM SHALL <behavior>`                            |
| Event-driven      | `WHEN <trigger> THE SYSTEM SHALL <behavior>`             |
| State-driven      | `WHILE <state> THE SYSTEM SHALL <behavior>`              |
| Unwanted behavior | `IF <condition> THEN THE SYSTEM SHALL <behavior>`        |
| Optional feature  | `WHERE <feature is present> THE SYSTEM SHALL <behavior>` |

Scenarios under user stories use `Given <state>`, `When <action>`, `Then <observable>`. A requirement without an observable is not finished.

## Requirement IDs

Inside its own change spec, an entry uses its bare ID (`FR-004`, `SC-002`, `PB-1`). Everywhere else (the living spec, other change specs, `supersedes:`, and `MODIFIED` and `REMOVED` blocks) it is qualified with the number of the change that added it: `<NNNN>/FR-###`. The linked plan's Traceability table and the verify criteria rows keep this change's own entries bare and qualify every other change's entries. A qualified ID is permanent; a modification or a split keeps it, and only a renumber before first merge (see Layout) changes it.

A change may modify or remove another change's entry only by its qualified ID. The target change counts as shipped when its directory is under `specs/changes/archive/` with `status: shipped` in the working tree. Until then, the dependent change's ship step stops, and its plan goes `blocked` with a blocker that names the target's qualified ID.

## Uncertainty

Make an informed default and record it under Assumptions rather than stalling. Mark only what a default cannot settle with `[NEEDS CLARIFICATION: <question>]`, at most three per spec, prioritized scope > security and privacy > user experience > technical. A spec with an open marker stays `draft`.

## Ship step

The ship step closes a change. It is the last item of the linked plan's final verification and runs at the end of each run that completes the plan; a re-ship is idempotent. Its changes go into the same PR as the plan's last task (with phased delivery, the final umbrella PR), never into a follow-up PR. Before step 1, check every modified or removed target (see [Requirement IDs](#requirement-ids)); when one is not shipped, stop without changing the spec, the living spec, or the change directory:

1. Set `status: shipped`.
2. Merge the change into its living spec (see Living spec merge), including the `## History` entry.
3. Move `specs/changes/<NNNN>-<slug>/` to `specs/changes/archive/<NNNN>-<slug>/`.

A change has **lifecycle drift** when any of these holds:

- its linked plan is `completed` or archived, but the ship step did not run;
- it has `status: shipped` outside `archive/`, or sits in `archive/` without `status: shipped` or without a History entry in its living spec;
- it has `status: parked` outside `parked/`, or sits in `parked/` without `status: parked`;
- its `status` is not exactly one lifecycle value.

A reopened `in_progress` change whose History entry exists only on its unmerged branch is not drift.

`/ac:run` final verification, `/ac:verify`, and `/ac:pr` treat drift on the delivered change as a failing gate. Drift on any other change is reported, never fixed silently; repairing an existing project's specs is the user's decision.

## Living spec merge

On ship, the session running `/ac:run` applies the change to `specs/<capability>/SPEC.md`. The body is organized by topic headings a reader recognizes, never by change:

- ADDED entries go under their topic with their qualified ID.
- MODIFIED entries replace the prior text in place, keep the ID, and add `(modified by <NNNN>)`.
- REMOVED entries are deleted.
- Struck-through descoped entries are not carried over, and PRESERVED statements are dropped (they described the unchanged baseline).

The living spec keeps the same body sections minus Clarifications and Deviations; checklists stay with the archived change. `## History` is the only per-change list: one `<NNNN>-<slug> — <date>` line per change.

A re-ship after a reopen merges by qualified ID: it replaces this change's entries, adds the missing ones, deletes the entries this change added earlier but no longer has, restores the entries it no longer modifies or removes from `git show origin/<base>:specs/<capability>/SPEC.md` (`<base>` is the final target that **merged** names; run `git fetch origin <base>` first), and keeps the change's one History line with the new date.

### Living spec size

A living spec stays readable for one person: at most 400 lines and at most 30 requirements. A capability names one user-facing area a reader recognizes (`meeting-room`, `task-queue`), not the whole product; `/ac:spec` targets the narrowest existing capability and proposes a new one when none fits. When a merge would push a living spec past either limit, the session running `/ac:run` stops before the merge and proposes a split: the new capabilities, the requirements each receives, and the History entries. The split runs only after the user approves it. Moved requirements keep their text and ID, and the old spec's History records each move as `split → specs/<capability>/SPEC.md`.

A living spec that is already past a limit does not block a ship: the merge goes ahead, and the first ship that touches it reports it as size drift with a split proposal; size drift is not lifecycle drift and fails no gate. The user's decision is recorded in that spec's History (`split → …`, or `Split: declined <YYYY-MM-DD> — <reason>`), and later ships follow it without asking again.

## Traceability

The plan derived from a spec carries a **Traceability** table: every `FR-###`, `SC-###`, and `PB-<n>` maps to at least one task and one evidence source. Verification reports every criterion with its evidence; a criterion without evidence blocks `READY`. A descoped entry cites its move instead (see Descoping).
