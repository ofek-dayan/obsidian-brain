# Obsidian Setup Skill

One-time setup: installs Obsidian second brain to `~/.claude/obsidian/`, patches global settings, and starts Docker.

Run this skill when the user invokes `/obsidian-setup` or says "setup obsidian" / "initialize obsidian brain".

## Steps

### 1. Check if already installed
```bash
[ -d "$HOME/.claude/obsidian" ] && echo "already installed" || echo "fresh install"
```

### 2. Create infra directory
```bash
mkdir -p "$HOME/.claude/obsidian/scripts" "$HOME/.claude/obsidian/vault" "$HOME/.claude/obsidian/obsidian-config"
```

### 3. Write Dockerfile
```bash
cat > "$HOME/.claude/obsidian/Dockerfile" << 'EOF'
FROM lscr.io/linuxserver/obsidian:latest

# Enable CDP access for CLI commands
RUN sed -i 's|${BIN} \\|${BIN} --remote-debugging-port=9222 \\|' /usr/bin/obsidian

# Auto-enable CLI on vault open
COPY scripts/enable-cli-on-start.sh /custom-cont-init.d/99-enable-cli.sh
RUN chmod +x /custom-cont-init.d/99-enable-cli.sh

# Simple CLI wrapper
COPY scripts/ob /usr/local/bin/ob
RUN chmod +x /usr/local/bin/ob
EOF
```

### 4. Write docker-compose.yml
```bash
cat > "$HOME/.claude/obsidian/docker-compose.yml" << EOF
services:
  obsidian:
    build: .
    container_name: obsidian
    shm_size: "1gb"
    ports:
      - "3000:3000"
      - "3001:3001"
    volumes:
      - $HOME/.claude/obsidian/vault:/config/obsidian-vault
      - $HOME/.claude/obsidian/obsidian-config:/config
    environment:
      - PUID=1000
      - PGID=1000
      - TZ=Asia/Jerusalem
    restart: unless-stopped
EOF
```

### 5. Write scripts
```bash
cat > "$HOME/.claude/obsidian/scripts/ob" << 'EOF'
#!/usr/bin/env python3
"""Simple CLI wrapper: ob search query=memory"""
import asyncio, json, sys, subprocess, websockets

async def run():
    r = subprocess.run(["curl", "-s", "http://localhost:9222/json"], capture_output=True, text=True)
    pages = json.loads(r.stdout)
    page = next((p for p in pages if "obsidian" in p.get("url", "") and p["type"] == "page"), None)
    ws_url = page["webSocketDebuggerUrl"].replace("0.0.0.0", "localhost")
    async with websockets.connect(ws_url) as ws:
        args = json.dumps(sys.argv[1:])
        await ws.send(json.dumps({
            "id": 1, "method": "Runtime.evaluate",
            "params": {
                "expression": f"(async()=>await window.handleCli({args}))()",
                "returnByValue": True, "awaitPromise": True
            }
        }))
        r = await ws.recv()
        print(json.loads(r)["result"]["result"]["value"])

asyncio.run(run())
EOF

cat > "$HOME/.claude/obsidian/scripts/enable-cli-on-start.sh" << 'EOF'
#!/bin/bash
(
  sleep 20
  for i in $(seq 1 10); do
    WS_URL=$(curl -s http://localhost:9222/json 2>/dev/null | python3 -c "
import json,sys
try:
    pages=json.load(sys.stdin)
    p=next((x for x in pages if 'obsidian' in x.get('url','') and x['type']=='page'),None)
    print(p['webSocketDebuggerUrl'].replace('0.0.0.0','localhost')) if p else None
except: pass
" 2>/dev/null)
    if [ -n "$WS_URL" ]; then
      python3 -c "
import asyncio,json,websockets
async def run():
    async with websockets.connect('$WS_URL') as ws:
        await ws.send(json.dumps({'id':1,'method':'Runtime.evaluate','params':{'expression':'app.vault.setConfig(\"cli\",true)','returnByValue':True}}))
        await ws.recv()
        print('[cli] Enabled')
asyncio.run(run())
"
      break
    fi
    sleep 5
  done
) &
EOF

chmod +x "$HOME/.claude/obsidian/scripts/ob" "$HOME/.claude/obsidian/scripts/enable-cli-on-start.sh"
```

### 6. Initialize vault with index + log
```bash
cat > "$HOME/.claude/obsidian/vault/index.md" << 'EOF'
# Vault Index

Master catalog. Read this first before searching. Updated on every create/update.

## User & Preferences
| Note | Summary |
|------|---------|
| (none yet) | — |

## Project Knowledge
| Note | Summary |
|------|---------|
| (none yet) | — |

## Architecture & Decisions
| Note | Summary |
|------|---------|
| (none yet) | — |

## Gotchas & Lessons
| Note | Summary |
|------|---------|
| (none yet) | — |
EOF

cat > "$HOME/.claude/obsidian/vault/log.md" << EOF
# Memory Log

Append-only. One entry per session. Format: \`## [YYYY-MM-DD] type | description\`

## [$(date +%Y-%m-%d)] setup | Obsidian second brain initialized via obsidian-brain plugin
EOF
```

### 7. Patch ~/.claude/settings.json
```bash
SETTINGS="$HOME/.claude/settings.json"
TMP=$(mktemp)

# Add autoMemoryEnabled: false and SessionStart hook
jq '
  .autoMemoryEnabled = false |
  .hooks.SessionStart = [
    {
      "matcher": "",
      "hooks": [
        {
          "type": "command",
          "command": ("cd " + env.HOME + "/.claude/obsidian && docker compose up -d 2>&1 | tail -1 && open http://localhost:3000")
        }
      ]
    }
  ]
' "$SETTINGS" > "$TMP" && mv "$TMP" "$SETTINGS"
echo "settings.json patched"
```

### 8. Build and start Docker
```bash
cd "$HOME/.claude/obsidian" && docker compose up -d --build && open http://localhost:3000
echo "Obsidian brain ready at http://localhost:3000"
```
