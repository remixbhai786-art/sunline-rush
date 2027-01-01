# Token Optimization Skill Audit — `bm629/agent-skills/skills/token-optimization/SKILL.md`

> **Inspected via `gh api`:** `repos/bm629/agent-skills/contents/skills/token-optimization/SKILL.md` (v`1.8.3`, MIT, 13★, last pushed `2026-10-31`) plus `references/{measurement-and-budgets,prompt-caching,context-management,agent-loop-patterns,output-and-verification}.md`.
> **Local `save_skill` status:** `save_skill` tool is **not available** in `glass-researcher`'s declared toolset, so the skill was **not** installed locally. No local skill files were modified.

---

## 1. Security & Cleanliness Check
- **Clean:** Pure markdown documentation (no executable scripts, no `assets/`, no external fetch hooks, no credential requests, no prompt-injection directives).
- **Verdict on saving later:** Safe to save as a selective reference card if desired, **but NOT blindly verbatim** as an always-loaded system rule — ironically, loading a ~5k-token skill on every session would violate its own Step 3 rule!

---

## 2. Verified High-Signal Tactics (Actually Save Tokens Without Hurting Quality)

| Tactic | Why It Genuinely Works | Concrete Application |
|---|---|---|
| **Optimize `tokens-per-task`, not `tokens-per-request`** | Correctly catches the #1 trap: shrinking a prompt so aggressively that the agent loops 5× more times costs far *more* total tokens. | Give complete upfront briefs/constraints; don't withhold file paths that force guessing rounds. |
| **Prefix caching discipline (Step 2)** | Provider KV-prefix caches hash byte-identical leading blocks. Moving timestamps/IDs to the end and appending state changes instead of mutating early turns preserves cache hits. | Keep system instructions, tool schemas, and pinned specs static at the front; never edit earlier context in place. |
| **Slim always-loaded files & unused MCP servers (Step 3)** | Every byte of `AGENTS.md`/`CLAUDE.md`, memory files, and enabled MCP tool definitions is re-paid on *every* turn. | Keep instruction files terse, bulleted, and free of default reminders; prefer lightweight CLI tools (`gh`) over heavy always-on MCP schemas when equivalent. |
| **Observation masking (Step 5)** | Tool outputs (full logs, huge diffs, large files) dominate total token spend. Returning `[file: N lines, symbols]` or bounded slices (`head`/`tail` + exit code) keeps raw files addressable without dragging bytes forward forever. | Slice reads with line ranges, bound `git`/`gh`/build logs, and resize UI screenshots only as large as needed for legibility. |
| **Batch / parallel tool calls (Step 7)** | Every sequential assistant turn re-transmits the full conversation context; batching independent calls is **multiplicatively** cheaper. | Issue independent reads/searches/edits in one turn instead of one call per turn. |
| **Sub-agent context isolation (Step 7)** | Narrow search/research runs burn raw output tokens in a disposable child context and return only a compact synthesis to the main loop. | Delegate broad repo scans or external doc audits and return distilled findings. |
| **Complexity-matched model routing & output filler cuts (Steps 6 & 8)** | Output tokens are typically 3–5× pricier than input; cutting "Sure! Great question!" filler and routing simple lookups to cheaper models pays back fast. | Use concise structured handoffs (bullet/table specs) between agents. |
| **Hard rule: never prune system/safety headers** | Protects task invariants and avoids silent policy/constraint regressions during compaction. | Always pin primary goal & ownership rules during summarization. |

---

## 3. Hype, Unverified Numbers & Traps to Discount

| Claim in `SKILL.md` | Honest Assessment |
|---|---|
| `"Compaction: 50–70% reduction at <5% quality loss"`, `"Masking: 60–80%"`, `"Prefix cache ≥ 70%"` | **Unverified / uncited.** No benchmarks, tasks, models, or eval harness ship with the repo (`No assets/ or scripts/ ship in v1`). Treat as rough intuition, never guaranteed targets. |
| **Depth-tier picker before every `≥200`-word answer** (`essential / moderate / detailed / exhaustive`) | **Counterproductive for autonomous/coding agents.** Adding a prompt-response round-trip just to ask verbosity *increases* total tokens-per-task and stalls execution. Only sensible in casual Q&A. |
| **Anti-anxiety budget injection** (`"Context budget: ~180k tokens remaining. Continue working at full depth."`) | **Unverified prompt folklore.** Hardcoding fake headroom numbers can actively mislead a model when real context *is* near limit. Omit unless injected programmatically from real remaining-token counts. |
| **Drop failed tool calls past the fix** | **Subtle risk.** Fully deleting why an attempt failed can make an agent re-try the same dead end after compaction. Keep a **1-line failure lesson** (`"approach X failed due to Y -> switched to Z"`). |
| **`chars / 4` heuristic & `15×–40×` output multipliers** | Rough ballpark only (`±15%` claim is optimistic on shaders, minified JSON, regex, or symbol-heavy GDScript where tokenization runs closer to `chars / 2.5–3`). |
| **Arbitrary ceilings** (`<1,500` tok `AGENTS.md`, `~10` MCP cap, `MAX_THINKING_TOKENS=1k–4k`, `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE`) | **Host-specific & opinionated.** Several entries in its cross-agent table are `n/a`, and capping thinking aggressively on shader/math/concurrency bugs causes extra failed iterations (hurting `tokens-per-task`). |
| **Version / maturity context** | Small repo (13★, no scripts/tests). Solid checklist synthesis of widely known LLM context-engineering principles, **not** novel verified research or tooling. |

---

## 4. Bottom-Line Recommendation
- **Adopt the 6 core engineering habits** (tokens-per-task framing, stable-prefix discipline, bounded observation masking, parallel tool batching, sub-agent context isolation, concise structured handoffs).
- **Ignore** the depth-tier picker for coding tasks, hardcoded fake headroom messages, uncited percentage claims, and aggressive thinking-budget caps on complex debugging.
- **Note on `save_skill`:** Not exposed in this worker's toolset; if the user wants it saved as a personal skill later, trim out the filler/uncited ranges and keep a compact `< 1,000`-token reference card.
