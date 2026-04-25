#!/bin/bash
set -e

OBSIDIAN_DIR="$HOME/.claude/obsidian"
SETTINGS="$HOME/.claude/settings.json"

echo "[obsidian-brain] Installing..."

# 1. Create directories
mkdir -p "$OBSIDIAN_DIR/scripts" "$OBSIDIAN_DIR/vault" "$OBSIDIAN_DIR/obsidian-config"

# 2. Write Dockerfile
cat > "$OBSIDIAN_DIR/Dockerfile" << 'EOF'
FROM lscr.io/linuxserver/obsidian:latest

RUN sed -i 's|${BIN} \\|${BIN} --remote-debugging-port=9222 \\|' /usr/bin/obsidian

COPY scripts/enable-cli-on-start.sh /custom-cont-init.d/99-enable-cli.sh
RUN chmod +x /custom-cont-init.d/99-enable-cli.sh

COPY scripts/ob /usr/local/bin/ob
RUN chmod +x /usr/local/bin/ob
EOF

# 3. Write docker-compose.yml
cat > "$OBSIDIAN_DIR/docker-compose.yml" << EOF
services:
  obsidian:
    build: .
    container_name: obsidian
    shm_size: "1gb"
    ports:
      - "3000:3000"
      - "3001:3001"
    volumes:
      - $OBSIDIAN_DIR/vault:/config/obsidian-vault
      - $OBSIDIAN_DIR/obsidian-config:/config
    environment:
      - PUID=1000
      - PGID=1000
      - TZ=Asia/Jerusalem
    restart: unless-stopped
EOF

# 4. Write ob CLI script
cat > "$OBSIDIAN_DIR/scripts/ob" << 'EOF'
#!/usr/bin/env python3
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

# 5. Write enable-cli script
cat > "$OBSIDIAN_DIR/scripts/enable-cli-on-start.sh" << 'EOF'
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
asyncio.run(run())
"
      break
    fi
    sleep 5
  done
) &
EOF

chmod +x "$OBSIDIAN_DIR/scripts/ob" "$OBSIDIAN_DIR/scripts/enable-cli-on-start.sh"

# 6. Init vault
if [ ! -f "$OBSIDIAN_DIR/vault/index.md" ]; then
cat > "$OBSIDIAN_DIR/vault/index.md" << 'EOF'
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

## Gotchas & Lessons
| Note | Summary |
|------|---------|
| (none yet) | — |
EOF

cat > "$OBSIDIAN_DIR/vault/log.md" << EOF
# Memory Log

Append-only. One entry per session.

## [$(date +%Y-%m-%d)] setup | obsidian-brain installed
EOF
fi

# 7. Patch settings.json
if [ ! -f "$SETTINGS" ]; then
  echo '{}' > "$SETTINGS"
fi

TMP=$(mktemp)
jq '
  .autoMemoryEnabled = false |
  .extraKnownMarketplaces["obsidian-brain"] = {
    "source": { "source": "github", "repo": "ofek-dayan/obsidian-brain" }
  } |
  .enabledPlugins["obsidian-brain@obsidian-brain"] = true |
  .hooks.SessionStart = (
    (.hooks.SessionStart // []) +
    [{
      "matcher": "",
      "hooks": [{
        "type": "command",
        "command": ("cd " + env.HOME + "/.claude/obsidian && docker compose up -d 2>&1 | tail -1 && open http://localhost:3000")
      }]
    }]
  )
' "$SETTINGS" > "$TMP" && mv "$TMP" "$SETTINGS"

echo "[obsidian-brain] settings.json patched"

# 8. Start Docker
echo "[obsidian-brain] Starting Obsidian..."
cd "$OBSIDIAN_DIR" && docker compose up -d --build

echo ""
echo "[obsidian-brain] Done! Restart Claude Code to activate."
echo "  Obsidian UI: http://localhost:3000"
