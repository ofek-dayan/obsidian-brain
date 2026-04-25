# Obsidian Skill

Interact with the Obsidian knowledge graph running in Docker. Use `docker exec obsidian ob <command>` for all vault operations. Never read or write vault files directly.

## Core Commands

```bash
# Search
docker exec obsidian ob search query="your query"
docker exec obsidian ob search:context query="your query"

# Read / Write
docker exec obsidian ob read file="Note Name"
docker exec obsidian ob create name="Note Name" content="# Title\n\nContent with [[wiki-links]]"
docker exec obsidian ob append file="Note Name" content="\n\nAdditional content"
docker exec obsidian ob prepend file="Note Name" content="Prepended content\n\n"

# List / Explore
docker exec obsidian ob files
docker exec obsidian ob files folder="FolderName"
docker exec obsidian ob tags counts
docker exec obsidian ob backlinks file="Note Name"
docker exec obsidian ob links file="Note Name"
docker exec obsidian ob orphans
docker exec obsidian ob unresolved

# Tasks
docker exec obsidian ob tasks todo
docker exec obsidian ob tasks done
docker exec obsidian ob tasks verbose

# Properties
docker exec obsidian ob property:set name="status" value="active" file="Note Name"
docker exec obsidian ob property:read name="status" file="Note Name"

# Move / Rename / Delete
docker exec obsidian ob rename file="Old Name" name="New Name"
docker exec obsidian ob move file="Note Name" to="FolderName/"
docker exec obsidian ob delete file="Note Name"
```

## Note Format (atomic notes)

```markdown
# Note Title

One concept per note. Use [[wiki-links]] to connect ideas.

#tag1 #tag2

## Section

Content here.

Related: [[Other Note]], [[Another Note]]
```

## When to Use

- Before any feature/investigation: search vault first
- After learning something new: create or update a note immediately
- When asked what you know/remember: search vault, not native memory

## Tips

- `file=` resolves by name (like wikilinks), `path=` is exact
- Quote values with spaces: `name="My Note"`
- Use `\n` for newlines in content
- `format=json` available on most list commands
