# Shatter Armor
A Roblox movement shooter with war machines, built by AI. Claude planned it; Ternary Bonsai 2.5 27B
(running on your computer) builds it; you playtest and publish.

**State today:** a movement prototype (sprint, slide, double jump, wall run, a practice map), tested
rules for combat, 18 planned tasks. It has **not yet been run inside Roblox Studio**. No guns in game yet.

## 1. The model (read this carefully)
- Computer: 16 GB memory minimum, 24 GB or more recommended, more so with Studio open.
- LM Studio: download `prism-ml/Ternary-Bonsai-2.5-27B-GGUF`, the **Q2_0** file without "mtp" in its name.
  PTQ1_0 and PQ2_0 files need PrismML's own llama.cpp and will not load.
- **LM Studio's llama.cpp runtime must be build b11556 or newer.** Older builds load the file and print
  nonsense without any error. Check in the Runtime settings and update (try the beta channel if needed).
  If no new enough runtime is offered, run PrismML's server instead
  (https://github.com/PrismML-Eng/Bonsai-demo) and set `SA_BASE_URL` to its `/v1` address.
- Load with context length 65536. Sampling: temperature 1.0, top-p 0.95, top-k 20, min-p 0.
- Start the local server (Developer tab, port 1234).

## 2. Tools
Install Git, Python 3, Node.js and Roblox Studio. Then:
```
npm i -g opencode-ai@1.19.6
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
# open a new terminal, then inside this folder:
rokit install
rojo plugin install
```
Windows: install Rokit as described at https://github.com/rojo-rbx/rokit, and use `python` for `python3`.
opencode is the "hands": it lets the model read and write files and run commands. LM Studio only serves
the model; its chat window cannot run this loop by itself.

## 3. Roblox Studio
1. New Baseplate. Save it to Roblox, keep it private.
2. Game Settings, Avatar: R15.
3. Assistant, "...", Manage MCP Servers: turn on **Enable Studio as MCP server**.
4. In a terminal here run `rojo serve`, then in Studio open the Rojo plugin and press Connect.
5. Press Play. You should be able to move, slide, and wall run on the blue and orange walls.
   Whatever feels broken is the first thing task T01 should fix. Stop `rojo serve` afterwards.

## 4. Run the builder
```
python3 scripts/agent_loop.py --doctor     # checks everything, changes nothing
python3 scripts/agent_loop.py              # logic tasks, Studio not needed
python3 scripts/agent_loop.py --studio     # everything; Studio open
```
For each task it builds, runs the checks, has a fresh session review the change, and commits only if both
pass. After 3 failures it throws the change away, writes `help/<task>.md` and shows a notification.
**Send that file to Claude.** When it finishes, open `help/PLAYTEST_ME.md` and try what it lists.
After a fix, `--retry T04` runs a stuck task again.

**Do not edit this folder while the loop runs:** when it rejects a change it wipes uncommitted files.

Safety: the loop approves the model's actions automatically. The block lists in `opencode.json` are
guard rails, not a sandbox. Run it in a separate user account if the computer holds anything sensitive,
and keep a copy of your place file. Roblox warns that a connected tool can read and change any place you can open. The loop blocks
opening, closing and saving places; LM Studio chat does not.

## 5. MCP in LM Studio's chat (optional, for asking the model things by hand)
The loop does not use this; `opencode.json` already configures its own servers. In LM Studio: Program
tab, Install, Edit mcp.json (Mac paths shown):
```json
{
  "mcpServers": {
    "roblox": { "command": "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP" },
    "github": {
      "url": "https://api.githubcopilot.com/mcp/",
      "headers": { "Authorization": "Bearer YOUR_TOKEN", "X-MCP-Toolsets": "repos,issues" }
    },
    "search": { "url": "https://mcp.exa.ai/mcp" },
    "fetch": { "command": "uvx", "args": ["mcp-server-fetch==2026.12.11"] },
    "files": { "command": "npx", "args": ["-y", "@modelcontextprotocol/server-filesystem@2.4.3", "/full/path/to/this/folder"] }
  }
}
```
Windows Roblox entry: `"command": "cmd.exe", "args": ["/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"]`.
`uvx` comes with https://docs.astral.sh/uv/. Turn on only what you need; every tool uses context.

**GitHub token (optional):** GitHub, Settings, Developer settings, fine-grained token, only this
repository, Issues read and write (add Contents read for the chat setup). For the loop:
`export GITHUB_PAT=...` before running. Never put a token in this repository.

## What only you can do
Playtest for feel, test on a phone, approve art and sound, verify your Roblox account, publish, create
passes and products, answer the content questionnaire, and bring stuck tasks to Claude.
