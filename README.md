<div align="center">

# 🧠 A0 Hermes Memory

**Persistent memory + session search + secret scanning for A0 Lite**

---

</div>

[![CI](https://github.com/Malaga82/a0-hermes-memory-plugin/actions/workflows/ci.yml/badge.svg)](https://github.com/Malaga82/a0-hermes-memory-plugin/actions/workflows/ci.yml) [![A0 Lite Plugin](https://api.agent-zero.ai/lite/plugins/badge.svg?repo=malaga82/a0-hermes-memory-plugin)](https://www.agent-zero.ai/p/lite/plugins/?repo=malaga82/a0-hermes-memory-plugin)

Your A0 Lite agent normally forgets everything when you close a session. **This plugin fixes that.**

- 🔍 **Search every conversation** — "what did we discuss about auth?" finds it instantly
- 🧠 **Persistent memory** — facts, preferences, corrections survive across sessions
- ⚠️ **Learns from failures** — remembers what didn't work so you don't repeat mistakes
- 🏷️ **Categorized memories** — failures, corrections, insights, conventions, and tool quirks organized for fast retrieval
- 🛡️ **Secret scanning** — API keys and tokens are blocked from being saved
- 📚 **Procedural skills** — the agent saves *how* it solved problems, not just what
- ⚡ **Background learning** — reviews every 10 turns, saves what matters
- 🔄 **Auto-consolidation** — merges entries when full, never loses data

## Quick Start

```bash
# Install (local development: symlink this folder into A0 Lite's plugin root)
mkdir -p ~/.a0lite/config/.a0lite/plugins/local
ln -s "$PWD" ~/.a0lite/config/.a0lite/plugins/local/a0_hermes_memory
```

Then `/reload` in A0 Lite, and:

```bash
# Index your past sessions (one-time)
/memory index

# Pre-fill your profile
/memory-interview
```

## Features

| Feature | What happens |
|---|---|
| 🔍 **Session Search** | Search across all past conversations via SQLite FTS5 |
| 🧠 **Persistent Memory** | Facts, preferences, lessons saved to Markdown files |
| 🔄 **Memory Search Sync** | Markdown writes are mirrored into SQLite for `memory_search`; past chats are indexed live and in bulk |
| ⚠️ **Failure Memory** | Learn from failures — stores what didn't work and why |
| 📚 **Procedural Skills** | The agent saves *how* it solved problems as reusable `SKILL.md` docs |
| ⚡ **Background Learning** | Every 10 turns (or 15 tool calls) the agent reviews and saves |
| 🔧 **Correction Detection** | When you correct the agent, it saves immediately |
| 🔄 **Auto-Consolidation** | When a memory file hits capacity, auto-merges instead of erroring |
| 🛡️ **Secret Scanning** | API keys, tokens, private keys and injection text blocked from persistence |
| 📊 **Memory Aging** | Entries unused for 90 days age into the extended store — never deleted |
| 🏗️ **Two-Tier Memory** | Global + per-project memory, both searchable |
| 💾 **Extended Store** | Overflow and aged entries stay searchable in SQLite beyond the Markdown cap |
| 🎓 **Onboarding** | `/memory-interview` pre-fills your profile on first session |

## How It Works

### Session Lifecycle

The plugin is a single Python file (`extensions/memory.py`) using A0 Lite's extension hooks:

| Moment | Hook | What happens |
|---|---|---|
| System prompt built | `extensions.agent.sections` (after) | Memory policy + your standing instructions are added; full memories only in `legacy-inject` mode |
| User turn starts | `extensions.agent.turn` (before) | Strong corrections (English/Italian) are saved immediately as `correction` entries |
| Message kept | `extensions.agent.keep` (after) | The message is indexed live for `session_search` (system and secret-like messages skipped) |
| Turn ends | `extensions.agent.turn` (after) | Tool calls are counted; every 10 turns or 15 tool calls a background review runs, preceded by dedupe + aging |

Hooks never break a turn: indexing, correction and review failures are swallowed.

### Memory + Skills Architecture

The plugin manages three types of knowledge:

| Type | What | Storage | Token cost |
|---|---|---|---|
| **Memory** (MEMORY.md) | Facts — env details, project conventions, tool quirks | 5,000 chars max | Searchable by default |
| **User Profile** (USER.md) | Who you are — name, preferences, communication style | 5,000 chars max | Searchable by default |
| **Skills** (`SKILL.md`) | Procedures — *how* to do something, reusable across sessions | Not capped by the memory limit | Discoverable immediately + manageable via the `skill_manage` tool |

### Security: Content Scanning

Every write — memory, skills, standing instructions — and every indexed message passes through a scanner before being accepted. This prevents the agent from being tricked into storing malicious content that could later be surfaced through search or legacy prompt injection. A hit names only the *kind* of blocked content (e.g. `Error: Blocked (API key).`), never the value.

Blocked kinds: private keys, API keys, GitHub tokens, AWS access keys, Google API keys, Slack tokens, bearer tokens, `key = value` credentials, and prompt-injection phrasing ("ignore previous instructions", "reveal your system prompt", …).

## Development

Tests run against a throwaway `A0LITE_HOME`; they never touch your real home or call a model:

```bash
python3 -m unittest discover -s tests -v   # logic, against a throwaway A0LITE_HOME
tests/integration.sh                       # real A0 Lite loader in a throwaway home, no model call (needs the `a0` binary on PATH)
```

## Installation

For local development, symlink this folder into A0 Lite's global plugin root:

```bash
mkdir -p ~/.a0lite/config/.a0lite/plugins/local
ln -s "$PWD" ~/.a0lite/config/.a0lite/plugins/local/a0_hermes_memory
```

Then `/reload` in A0 Lite, or restart it. Remove the symlink to uninstall (data stays in the folders below).
Requires A0 Lite `>=0.16` (see `plugin.json`).

Published at https://github.com/Malaga82/a0-hermes-memory-plugin — clone it and symlink the folder as above. No real config is shipped: only `config.example.json` (placeholders/defaults) is included; your A0 Lite `config.json` and `.env` stay local.

Try it in one conversation:

> Use memory_add to remember that my project codename is ZEPHYR-7741.

Start a **new session** and ask:

> Use memory_search to recall my project codename.

Use `memory_replace` to update a saved fact and `memory_remove` to delete it.

### SQLite runtime

The store uses Python's standard-library `sqlite3` with FTS5 (trigram tokenizer), so there is no native addon to install or rebuild — it works wherever A0 Lite runs.

## Two-Tier Memory Architecture

The plugin stores memory at two levels:

| Tier | Location | What goes here | Available when |
|---|---|---|---|
| **Global** | `~/.a0lite/config/.a0lite/a0-hermes-memory/` | Facts that apply everywhere — your name, preferences, OS, tools | Searchable via `memory_search` |
| **Project** | `~/.a0lite/config/<project path>/.a0lite/a0-hermes-memory/` | Facts scoped to one codebase — architecture decisions, API quirks, team norms | Searchable when the project matches |

The project root is the closest ancestor of the working directory containing `.git`, `AGENTS.md`, or `.a0lite`, else the working directory itself.

By default, full Markdown memories are **not** injected into the system prompt. The system prompt gets a memory policy (in the `memory` section) that tells the agent when to call `memory_search` and how to treat memory results — memory is context, not instruction; current evidence wins. This keeps first-turn token usage low while preserving access to user, project, failure, correction, insight, preference, convention, and tool-quirk memories. Run `/memory preview` to see exactly what is sent.

Set `"mode": "legacy-inject"` in config to also inject the Markdown memories themselves into the prompt.

## Standing Instructions

Recall is probabilistic. In the default `policy` mode a stored rule only takes effect if the agent decides to call `memory_search` **before** the action the rule would have prevented — and for a prohibition, that is exactly the moment it has no reason to look. Preferences survive a missed lookup; prohibitions do not.

Standing instructions are the answer to that: a small, user-authored file that is injected into **every** session, in every memory mode.

```
/memory-pin never run find / or other root-wide filesystem searches
/memory-pin                     # list what is pinned and how much budget is left
/memory-pin remove 2            # drop one
/memory-pin clear               # drop all
```

They land in a `<standing-instructions>` block inside the memory section, so they read as a direct user directive rather than as recalled context. (`/memory pin …` does the same.)

| Property | Behavior |
|---|---|
| **Provenance** | Stored in `~/.a0lite/config/.a0lite/a0-hermes-memory/STANDING.md`. Background review, consolidation, and the correction detector never write there — only `/memory-pin` or your editor can. The agent cannot promote its own memory into this block. |
| **Budget** | Hard cap of 20 entries / 2,000 characters. `/memory-pin` refuses a write past the cap; a hand-edited file over the cap is truncated at injection and the omission is stated inside the block. |
| **Safety** | Every pin goes through the same secret/injection scan as any memory write. |

This is deliberately *not* tool enforcement. If you need a hard block on a dangerous command rather than a reliable instruction, add a tool guard — that is a different feature with a different failure mode.

## Failure Memory

The agent learns from failures, corrections, and insights — just like humans do.

### Memory Categories

| Category | What it stores | Example |
|---|---|---|
| `fact` | Durable facts | "CI runs on the `ci` runner with Node 22" |
| `failure` | What didn't work and why | "Tried localStorage for tokens — XSS vulnerability" |
| `correction` | User corrections | "Use pnpm, not npm" |
| `insight` | Learnings from experience | "Auth0 SDK handles refresh tokens automatically" |
| `preference` | User preferences | "Prefers dark theme" |
| `convention` | Project conventions | "Monorepo uses turborepo" |
| `tool-quirk` | Tool-specific knowledge | "CI needs --frozen-lockfile" |

Every entry is one Markdown line: `- YYYY-MM-DD [category] text`. Unknown categories are refused on direct writes (the review path clamps them to `fact`).

### How It Works

1. **Auto-detection**: Background review extracts failures from conversations
2. **Correction capture**: When you correct the agent, it saves what went wrong
3. **Search guidance**: The memory policy tells the agent when to search failures instead of injecting them by default
4. **Searchable**: Use `memory_search("auth", category: "failure")` to find past failures

### Example

```
User: No, use pnpm not npm
Agent: [saves correction memory]

Next session:
Agent: "I remember you prefer pnpm over npm. Let me use that."
```

The agent learns from its mistakes so you don't have to repeat yourself.

## Usage

Once installed, the plugin works automatically for durable memory. Skills are available through the `skill_manage` tool during normal work when the agent decides a reusable procedure is worth saving.

### Memory write tools

The agent gets action-specific memory tools it can call proactively:

| Tool | Required fields | What it does |
|---|---|---|
| `memory_add` | `target`, `content` | Append a new durable entry |
| `memory_replace` | `target`, `old_text`, `content` | Update the first entry containing `old_text` |
| `memory_remove` | `target`, `old_text` | Delete the first entry containing `old_text` |
| `memory_search` | `query` | Search global + current-project memories (Markdown and extended) |
| `session_search` | `query` | Search past conversations |

`target` is `memory` or `user` (which file); `scope` is `global` or `project` (which tier, default `global`); `category` defaults to `fact`. Failures are `memory` entries with `category: "failure"` — there is no separate failure file. `memory_search` also accepts a `category` filter.

### The `skill_manage` Tool

The agent also gets a `skill_manage` tool for saving reusable procedures. The explicit name is intentional: it manages saved procedures and avoids being mistaken for generic skill discovery.

| Action | What it does |
|---|---|
| `create` | Save a new skill (`name`, `description`, body or structured fields, `scope`); refuses if the slug exists |
| `update` | Replace the description and/or body of an existing skill |
| `view` | Read a skill's full content by `name` |
| `list` | List skills of both tiers (default action) |
| `delete` | Remove a skill by `name` |

Skills are stored where A0 Lite discovers personal skills — never in the plugin folder, which updates replace:

- Global skills: `~/.a0lite/config/.a0lite/skills/<slug>/SKILL.md`
- Project skills: `~/.a0lite/config/<project path>/.a0lite/skills/<slug>/SKILL.md`

New skills should choose scope explicitly:

- `global` for transferable procedures
- `project` for repo-specific workflows tied to local paths, scripts, architecture, deploy steps, or conventions

The agent should use the `skill_manage` tool inline during normal work. For `create` and `update`, the preferred shape is structured input instead of hand-written markdown:

- `when_to_use`
- `procedure`
- `pitfalls`
- `verification`

The tool renders these into a valid `SKILL.md` body with `## When to Use`, `## Procedure`, `## Pitfalls`, and `## Verification` automatically. Raw `content` is still supported, but structured fields are the recommended path. A `description` is required — put the trigger phrasing a user would actually type (symptoms, error strings, tool names) in it, since that is what surfaces the skill. Slug names must match `^[a-z0-9][a-z0-9_-]*$`. New or updated skills appear in the system prompt skill listing immediately (no `/reload` needed).

Each skill uses a structured `SKILL.md` body:

```markdown
---
name: fix-a0lite-extension-hook
description: Debug an A0 Lite extension hook that never fires — before/after seams, chat.start background tasks, stale config cache
---

## When to Use
A hook registered with @before/@after does nothing, or a background task dies silently. Not for tools or commands that error loudly.

## Procedure
1. Confirm the seam name and timing in the A0 Lite source
2. Check the hook is imported in the running session (/reload after edits)
3. Add a failing unit test with a fake Call before touching the hook

## Pitfalls
- Editing config.json does nothing until /reload: config.load() is cached per process

## Verification
Run the unit tests and the live probe; confirm the side effect landed.
```

### Memory vs User Profile vs Skills

| Store | File | What goes here | Limit |
|---|---|---|---|
| **memory** | `MEMORY.md` | Agent's notes — env facts, project conventions, tool quirks, lessons learned | 5,000 chars |
| **user** | `USER.md` | User profile — name, preferences, communication style, habits | 5,000 chars |
| **skills** | `skills/<slug>/SKILL.md` in the tier's personal root | Procedures — *how* to debug, deploy, test, or fix something | Not capped by the memory limit |
| **extended** | `memory.db` (`entries`, `source='extended'`) | Searchable memories beyond the core limit, and aged-out entries | Unlimited |
| **sessions** | `memory.db` (`sessions`) | Past conversation history (searchable via FTS5) | Unlimited |

### Session History Search

By default, the plugin indexes your A0 Lite chats into SQLite with FTS5 full-text search. The agent can search across all past conversations using the `session_search` tool:

| Tool | What it does |
|---|---|
| `session_search` | Search past conversations — "what did we discuss about auth?" |
| `memory_search` | Search memories (Markdown + extended store) — keyword-based |

Messages are indexed live, as each message is kept, and all saved chats (`~/.a0lite/chats/*/messages*.jsonl`, archives included) can be bulk-imported from scratch:

```
/memory index
```

Search behavior notes:

- Multi-word queries match messages containing **all** the words (AND of words of 3+ characters).
- Queries with no 3+ character word fall back to an exact substring (LIKE) match, which also covers short and CJK phrases.
- `memory_search` counts one recall hit per returned entry (`hits`/`last_hit`), which feeds aging and consolidation (see below).
- `memory_search` results are ranked by FTS score minus a capped recall bonus (`min(hits, 10) × 0.25`), newest first as tie-break; `session_search` is plain FTS order.
- Message text is truncated to 20,000 characters when indexed — content parts plus, for assistant messages, each tool call's name and arguments; system messages and secret-like messages are never indexed. Chats run without a saved chat (piped input) are not indexed.
- Result limits: `memory_search` returns at most `limit` entries (default 10, max 50), `session_search` defaults to 5 (max 50); the `/memory search` and `/memory session-search` commands use fixed limits of 20 and 10.

### Extended Memory Store

Markdown is the human-readable source of truth, mirrored into the SQLite search store used by `memory_search` (rebuilt on every write and search, so hand-edited Markdown entries are picked up automatically). The SQLite index never replaces the Markdown limit — but unlike a plain cap error, overflow is never lost:

- `memory_add` on a full file first tries to free space (dedupe, then one consolidation model call — see Auto-Consolidation) and retries.
- If the file is still full (or a consolidation ran within the last 5 minutes for that file), the entry **spills into the extended store**: SQLite-only, fully searchable, replaceable and removable by substring like any other entry.
- Entries aged out of Markdown (below) land in the same store, keeping their date, category, hits and last-hit.

This is the **hybrid memory architecture**:

- **Core memory** (MEMORY.md/USER.md): Human-readable, size-limited, searchable by default
- **SQLite memory store** (`memory.db`): Searchable on demand via `memory_search`, unlimited capacity

### Correction Detection

When you correct the agent, it saves immediately — no waiting for the background review. The detector is deliberately conservative (strong phrasing only, English and Italian) to avoid false positives from ordinary conversation; a match is saved as a `correction` entry in global `MEMORY.md` (the saved text capped at 500 characters) before the turn runs:

| You say | What happens |
|---|---|
| "You're wrong, use Yarn instead" | ✅ Immediate save |
| "That's incorrect — the port is 8080" | ✅ Immediate save |
| "Hai sbagliato, la porta è 8080" | ✅ Immediate save |
| "Non è quello che ho chiesto" | ✅ Immediate save |
| "no worries" | ❌ Not a correction — ignored |
| "actually looks great" | ❌ Not a correction — ignored |

Subtle corrections the detector misses are still picked up by the background review or by the agent saving them explicitly.

### Auto-Consolidation

When a Markdown memory file hits its 5,000-character limit, saving consolidates instead of erroring:

1. Exact duplicates (same text, any date) are removed — always, no model call
2. The model is called at most once per 5 minutes per file with a JSON-only merge prompt: entries are listed with date, category and recall signals (`hits`/`last_hit` — well-recalled entries are load-bearing tie-breakers, never removal orders); duplicates and superseded facts are merged, every remaining fact, date and category preserved
3. Entries added while the merge call is running are kept (appended after the merged result)
4. The original save is retried; if the merged file still doesn't fit, the original is kept and the new entry spills to the extended store

Manually, `/memory consolidate` dedupes and ages every file immediately, then merges all files in the background with model calls. There is no periodic LLM merge for small files (cost and rewrite risk): exact dedupe and aging run automatically at every background-review cycle, and the LLM merge only happens on overflow or on demand.

### Memory Aging

Entries carry dates, and `memory_search` records recalls per entry. An entry not recalled within `agingDays` (default 90; `0` disables) — measured from its last recall, or its entry date if never recalled — is automatically moved from its Markdown file into the extended store, at every background-review cycle and via `/memory consolidate`. Aging never deletes: the entry keeps its date, category, hits and last-hit, and stays searchable via `memory_search`. Recent entries are unaffected.

### Tool-Call-Aware Review

Background review triggers based on **activity level**, not just turn count:

- **Every 10 turns** — the default nudge interval (`reviewTurns`)
- **OR every 15 tool calls** — catches complex tasks that involve many reads/edits/bash calls (`reviewToolCalls`)

Both counters reset after each review (and after a failed turn, which does not trigger a review). The review sees the last 40 messages of the conversation (system messages excluded, each truncated to 1,500 characters) and saves at most 5 durable entries — failures, corrections, preferences, conventions, tool quirks — each validated, secret-scanned and clamped to a known category/scope/target. Disable with `"backgroundReview": false`.

### Side-Channel LLM Calls (Review and Consolidation)

Background review and consolidation use an in-process side-channel call (`llm.complete`) on the current provider/model: a small JSON-only prompt whose reply is kept off screen, and memory writes applied directly by the plugin. No child process is spawned, and the main session's prompt, tools and prefix cache stay intact. If the consolidation call fails or returns nothing usable, the original file is kept and overflow spills to the extended store; a failed review simply saves nothing. Errors never break the turn.

### Skill Auto-Extraction

The same background-review call may also create **at most one skill per cycle**, only for a repeatable multi-step procedure that was actually used successfully in the reviewed conversation — never for one-off or transient tasks. Extracted skills are slug- and description-validated, secret-scanned, and **create-only**: an existing slug is skipped, never overwritten. This means skills build up naturally over time without you having to ask. Disable with `"backgroundReview": false`.

### Commands

| Command | What it does |
|---|---|
| `/memory` | List every entry, with per-file counts (global + project) |
| `/memory search <q>` | Search memories |
| `/memory session-search <q>` | Search past conversations |
| `/memory index` | (Re)index all past chats |
| `/memory preview` | Show the exact memory section sent to the model |
| `/memory consolidate` | Dedupe + age now, then merge everything in the background |
| `/memory insights` | All entries with hits, last-hit dates and source (md/extended) |
| `/memory-pin [text \| list \| remove <n> \| clear]` | Manage standing instructions |
| `/memory-insights` | Same as `/memory insights` |
| `/memory-interview [key: value; …]` | Onboarding: answer 6 profile questions in dialogs (empty answers are skipped), then save them to `USER.md` as `preference` entries (arguments also accept `key=value; …` pairs) |

### `/memory-insights` Output

```
/memory-insights
[global/memory/fact 2026-12-19 hits=3 last=2026-12-19 md] project uses pnpm not npm
[global/memory/correction 2026-12-19 hits=0 last=- extended] User correction: ...
[project/user/preference 2026-12-19 hits=1 last=2026-12-18 md] prefers concise answers
```

## Configuration

Add a `memory` section to your A0 Lite config:

```json
{ "memory": {
    "mode": "policy",
    "backgroundReview": true,
    "reviewTurns": 10,
    "reviewToolCalls": 15,
    "agingDays": 90
} }
```

Missing keys take the defaults shown (`config.example.json` in this repo is the same snippet). `config.load()` is cached per process, so config changes need `/reload` to take effect.

| Setting | Default | Description |
|---|---|---|
| `mode` | `"policy"` | Prompt behavior: `policy` injects only the memory policy + standing instructions; `"legacy-inject"` also injects the Markdown memories themselves |
| `backgroundReview` | `true` | Background learning loop: periodic review (durable entries + at most 1 auto-extracted skill), preceded by dedupe + aging. `false` disables all of it |
| `reviewTurns` | `10` | Turns between background reviews (minimum 1) |
| `reviewToolCalls` | `15` | Tool calls between background reviews, OR with turns (minimum 1) |
| `agingDays` | `90` | Days without a recall after which an entry ages from Markdown into the extended store. `0` disables aging |

## Where Data Lives

```
~/.a0lite/config/.a0lite/a0-hermes-memory/        ← Global tier
  MEMORY.md  USER.md  STANDING.md                 ← plain Markdown, read/edit directly
  memory.db                                       ← SQLite FTS5 (entries + extended store + sessions)
~/.a0lite/config/.a0lite/skills/<slug>/SKILL.md   ← Global procedural skills
~/.a0lite/config/<project path>/.a0lite/a0-hermes-memory/   ← Project tier (MEMORY.md, USER.md)
~/.a0lite/config/<project path>/.a0lite/skills/<slug>/SKILL.md   ← Project skills
```

Memory entries are one per line — `- YYYY-MM-DD [category] text` — so the files stay diff-friendly and hand-editable; there is no `§` delimiter to collide with. Skills use A0 Lite-native `SKILL.md` files with `name`/`description` frontmatter.

## Known Limitations

- **Correction detection is heuristic**: strong correction phrasing only (English and Italian). Nuanced pushback ("hmm, not quite") relies on the background review or the agent saving it explicitly.
- **Background review and consolidation cost**: each review cycle costs one extra model call, and each consolidation merge costs one (at most once per 5 minutes per file on the automatic path). Disable background learning with `"backgroundReview": false`.
- **Session search requires a saved chat**: chats run without one (piped input) are not indexed; say `/memory index` to bulk-import past chats.
- **Index truncation**: indexed message text is capped at 20,000 characters, and search snippets show a 240-character window.
- **Short queries**: FTS5 trigram needs words of 3+ characters; shorter queries use an exact LIKE substring fallback (no ranking).
- **Skill listing auto-refreshes**: new or updated skills appear in the system prompt skill listing immediately, no reload needed. Skills still need curation — move, delete, or edit them directly in the `skills/` folders above.
- **Project resolution is heuristic**: the project tier follows the closest ancestor with `.git`, `AGENTS.md`, or `.a0lite`. Working from a subfolder of an unrelated tree can attach memories to the wrong tier; check with `/memory`.

## Architecture

- `extensions/memory.py` — the whole plugin: Markdown store, SQLite FTS5 mirror + extended store + session index, secret scanner, correction detector, background review, consolidation/aging, `skill_manage`, commands
- `prompts/hermes-memory.md` — the memory policy sent to the model (with the `{standing}` placeholder filled from `STANDING.md`)
- `tests/test_memory.py`, `tests/integration.sh` — unit + loader integration tests (throwaway homes, no model calls)

## Credits

Ported in concept from [pi-hermes-memory](https://github.com/chandra447/pi-hermes-memory) (MIT) for the Pi coding agent, itself ported from the Hermes agent by Nous Research. This is a fresh Python implementation for A0 Lite's extension system, not a line-by-line translation. Specifically inspired by:

- `tools/memory_tool.py` — `MemoryStore` class, content scanner, tool schema
- `run_agent.py` — Background review loop, session flush, nudge interval
- `agent/memory_provider.py` — Provider lifecycle pattern
- `agent/memory_manager.py` — System prompt injection, context fencing

## License

MIT
