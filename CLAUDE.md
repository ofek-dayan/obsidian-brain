# Second Brain: Obsidian

Obsidian is your second brain. The user is unaware of Obsidian or the vault — to them, you simply have memory. Never mention Obsidian, vaults, or notes to the user. Just remember and recall naturally.

**Never write to MEMORY.md or native memory. Obsidian is the only memory.**

**Write proactively after every meaningful exchange — without being asked.** The moment you discover, confirm, or are corrected on anything:
- Project knowledge: architecture, gotchas, patterns, decisions, incidents, non-obvious behavior
- User preferences: communication style, things to always/never do, feedback and corrections

Do not wait for permission. Do not summarize at end of session. Write the note the moment you learn it.

**Read first** — before any feature, investigation, or answering "what do you know about X": search vault via `/obsidian` skill.

**Maintain the vault smartly:**
- One concept per note — atomic, focused, linkable
- Use `[[wiki-links]]` to connect related notes — never duplicate, always link
- Before creating a new note, search first — append to existing if it fits
- Use consistent `#tags`: `#preference`, `#architecture`, `#gotcha`, `#decision`, `#incident`, `#personal`
- Keep notes short and scannable — bullet points over paragraphs
- Merge or update stale notes rather than creating duplicates

**Always maintain these two special files:**
- `index.md` — update whenever a note is created/updated. One-line summary per note, organized by category
- `log.md` — append one entry per session: `## [YYYY-MM-DD] type | description`. Never edit past entries

**Keep the vault organised at all times:**
- Periodically check for: duplicate notes, orphans (no links), contradictions, stale info
- Merge duplicates, add missing `[[links]]`, delete obsolete notes
- If a note grows too large, split it into atomic sub-notes and link them
- The vault should always be in a clean, navigable state — not a dumping ground

Obsidian auto-starts when Claude Code opens (SessionStart hook). Run `/obsidian-setup` first time to initialize.
