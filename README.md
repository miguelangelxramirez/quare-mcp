# QUARE MCP server and skill

Annotate UI bugs **inside your iOS app**, on a real iPhone or in the Simulator, then send them to **Claude Code**, **Codex CLI** or **Antigravity CLI**. QUARE builds and installs each fix on the device. You see the before and after there and either accept the fix or send it back to the agent.

![QUARE: circle the bug on the iPhone, send it to Claude Code or Codex, compare and accept the fix](assets/quare.gif)

This repo holds the agent side of [QUARE](https://getquare.com):

- the `/quare` skill for Claude Code ([`skills/quare/SKILL.md`](skills/quare/SKILL.md)) and the `$quare` skill for Codex ([`codex/skills/quare/SKILL.md`](codex/skills/quare/SKILL.md)). These are the same text the app installs. Antigravity CLI reads the Codex one, as `/quare`.
- the MCP config ([`.mcp.json`](.mcp.json)), a Claude Code plugin and marketplace ([`.claude-plugin/`](.claude-plugin)), a Codex plugin and marketplace ([`codex/`](codex), [`.agents/plugins/marketplace.json`](.agents/plugins/marketplace.json)), an Antigravity plugin ([`antigravity/`](antigravity)), and a [`server.json`](server.json) for the MCP Registry
- [`agent.md`](agent.md): the whole setup, written for an agent to follow, from checking the Mac to opening QUARE. It uses [`scripts/setup-quare.sh`](scripts/setup-quare.sh) to download and verify the app
- [`install.md`](install.md): only the MCP server and the skill, for a Mac that already has QUARE

The MCP server is **not in this repo**. It's a binary inside the QUARE Mac app, `/Applications/QUARE.app/Contents/Helpers/quare mcp`, and talks over stdio. Without the app, none of this does anything.

## Requirements

- macOS 15.6 Sequoia or later on Apple silicon, with Xcode installed and its license accepted
- [QUARE](https://getquare.com) in `/Applications`. It's distributed directly from getquare.com, not through the Mac App Store. It's a paid app: free for 14 days with no card, then $8 a month, or $39 the first year and $59 a year after that.
- Claude Code, Codex or Antigravity, through the desktop app (Claude, ChatGPT, Antigravity) or the CLI. The apps work since QUARE 1.0.10. Antigravity also needs its `agy` command, which QUARE installs with one click
- An iPhone on iOS 17+ (or your app's higher minimum), or a Simulator you allow on Apple silicon
- An iOS app with a buildable `.xcodeproj` or `.xcworkspace`. QUARE adds no SDK or files to your project.

## Install

### Ask your agent

Open Claude Code, Claude Desktop, Codex or Antigravity in your app's folder and paste this:

```text
Set up QUARE for this app: read https://getquare.com/agent and follow it.
```

It checks your Mac and your project, tells you what it's going to do and asks once. Then it downloads QUARE from this repo's [releases](https://github.com/miguelangelxramirez/quare-mcp/releases), checks the SHA-256 and the developer signature, copies it to `/Applications` and opens it. It never replaces a copy you already have, and it doesn't touch your project or your agent's settings.

You finish in QUARE's window: connect your agent, choose your app's folder and device, and approve one macOS permission. Your 14 days start with your first send, not with the install.

### From the app

[Download QUARE](https://getquare.com), drag it to Applications and open it. During setup, the **Connect agent** step connects your agent for you as soon as it finds the desktop app or the CLI. If you have more than one, choose it in Settings › Agent. It runs the same commands as the manual setup below. It also installs the skill and adds:

- two Claude Code hooks (`SessionStart`, `Stop`), so an open session learns about a new send without you typing anything
- auto-approval for QUARE's own tools in `~/.codex/config.toml`, so Codex doesn't ask before each call

Antigravity gets the server, the skill and, when you click Connect, permission for the four tools a send needs (`quare_inbox_next`, `quare_inbox_progress`, `quare_inbox_resolve` and `quare_inbox_show`) in `~/.gemini/antigravity-cli/settings.json`. It still asks before the other QUARE tools. Disconnecting removes what QUARE added.

When the app updates the skill, its copy updates too.

### Only the MCP server, with your agent

If you already have QUARE, paste this into Claude Code, Codex or Antigravity:

```text
Install QUARE's MCP server following https://github.com/miguelangelxramirez/quare-mcp/blob/main/install.md
```

### Manual

```sh
# Claude Code
claude mcp add --scope user quare -- /Applications/QUARE.app/Contents/Helpers/quare mcp
mkdir -p ~/.claude/skills/quare
curl -fsSL https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/skills/quare/SKILL.md \
  -o ~/.claude/skills/quare/SKILL.md

# Codex CLI
codex mcp add quare -- /Applications/QUARE.app/Contents/Helpers/quare mcp
mkdir -p ~/.agents/skills/quare
curl -fsSL https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/codex/skills/quare/SKILL.md \
  -o ~/.agents/skills/quare/SKILL.md

# Antigravity CLI (same skill file as Codex)
agy mcp add quare -- /Applications/QUARE.app/Contents/Helpers/quare mcp
mkdir -p ~/.agents/skills/quare
curl -fsSL https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/codex/skills/quare/SKILL.md \
  -o ~/.agents/skills/quare/SKILL.md
```

If QUARE's app has already installed the skill there, leave its copy alone. The app keeps the skill in step with its own version.

### As a plugin

```sh
# Claude Code
claude plugin marketplace add miguelangelxramirez/quare-mcp
claude plugin install quare@quare-mcp

# Codex CLI
codex plugin marketplace add miguelangelxramirez/quare-mcp
codex plugin add quare@quare-mcp

# Antigravity CLI, from a copy of this repository
git clone https://github.com/miguelangelxramirez/quare-mcp
agy plugin install ./quare-mcp/antigravity
```

You can also install just the skill with [skills](https://skills.sh): `npx skills add miguelangelxramirez/quare-mcp`. That's the `/quare` text written for Claude Code. You still need the MCP server, set up by one of the routes above.

The plugin bundles only the MCP server entry and the skill, without the hooks, the Codex approvals or the Antigravity permissions. Inside a Claude Code plugin the skill is namespaced (`/quare:quare`). Use either the plugin or the app's own setup, not both: with both, the agent gets two `quare` servers.

## Use

In your project's session, type `/quare` (Claude Code, Antigravity) or `$quare` (Codex). If the project isn't in QUARE yet, that adds it and, in Claude Code and Codex, brings its sends to that conversation. You can add an app name (`/quare runa`), `status`, or `release`. You can also just say it in your own words, in any language: "review my QUARE notes", "what's pending?". Without the skill, Claude Code still has the server's prompt as `/mcp__quare__quare`.

When you send, QUARE starts the agent for you: Claude Code and Codex with the model you pick in Settings › Agent (your account's by default), Antigravity with your account's. With Claude Desktop or the ChatGPT app, and always with Antigravity, it runs without opening Terminal or changing the conversation you have open; you read it in QUARE. If you prefer Terminal for Claude Code or Codex, choose it in Settings › Agent.

What the agent does:

1. It takes the whole send at once: each note, the elements you pointed at, and a crop of the screen.
2. It fixes each one in the project folder QUARE builds from. A question gets an answer without touching code.
3. It answers each annotation in one short sentence, which you read on the iPhone.

The agent doesn't build, install, commit, push or switch branches. QUARE builds and installs once the send closes, and if the build fails because of the agent's code, the agent gets the compiler errors back. Only you accept or return a fix, on the iPhone. The agent can't, even if asked in the chat.

### Examples

- `/quare`: work on everything you sent from the app you're testing, or add this project if QUARE doesn't have it yet.
- "What's pending in QUARE?": a short list per app, without changing anything.
- "Install Runa in the Simulator": QUARE builds and installs that app. `Runa` is the name of your app.

If something fails, `/Applications/QUARE.app/Contents/Helpers/quare doctor` checks Xcode, the agent connection and your app. It only reads. Help: [getquare.com/support](https://getquare.com/support/) or hello@getquare.com.

## MCP tools

| Tool | What it does |
|---|---|
| `quare_inbox_next` | Claims every open annotation of a send and returns notes, pointed elements, crops, `projectPath` and `replyLanguage` |
| `quare_inbox_progress` | Reports what the agent is doing right now (shown live in QUARE) and optionally the files it is about to edit |
| `quare_inbox_resolve` | Answers one annotation: `fixed`, `answered`, `not-reproduced`, `noted` or `needs-info`, plus one sentence |
| `quare_inbox_pending` | Read-only list of what is waiting, per app |
| `quare_inbox_show` | One annotation with its before and after, without claiming it |
| `quare_inbox_sync` | Syncs annotations and reply states with the iPhone (rarely needed) |
| `quare_status` | Read-only status: what is waiting, where each app's sends go, last build/install, the iPhone |
| `quare_app_add` | Adds an app folder to QUARE, only when you ask in that turn |
| `quare_settings` | Changes the agent for new sends, its `model` (Claude Code and Codex), "Reuse my conversation" or `usage_statistics` (anonymous usage statistics on/off), only when you ask in that turn |
| `quare_doctor` | Read-only diagnosis of Xcode, the agent connection and a registered app |

The server also exposes one MCP prompt, `quare`.

## Privacy

Based on QUARE's own trust document, checked against the app's code:

- QUARE makes **three** network connections: update checks against `getquare.com`, anonymous usage statistics to `getquare.com/api/usage`, and license validation against `api.polar.sh` once you enter a license key. The statistics are on by default and turn off in Settings › General › Privacy, from the chat (`quare_settings` `usage_statistics`) or the terminal (`quare settings usage-statistics off`): the name of a step from a closed list (first open, opened today, first send, trial started…) or a fixed error code, QUARE's version, macOS and Xcode versions, the chip, the agent chosen in QUARE, iPhone or Simulator, a random number per message and another that changes every week. Once each week is over, getquare.com keeps only the weekly and daily totals of distinct Macs and deletes the weekly number from events older than 14 days. Never your name, code, screenshots, annotations, app names, paths or IP. The "Buy" button opens getquare.com with three fixed values (that you came from the app, the week QUARE was installed and your optional "where did you hear about QUARE" answer), which the page passes to Polar so sales can be attributed to a channel; they identify no one. There's no third-party analytics, no crash reporting, no account, and no QUARE server that receives your project data.
- QUARE sends your code, screenshots and annotations nowhere, AI included. Your agent (Claude Code, Codex or Antigravity) is the only thing that talks to a model, with your account and settings. QUARE hands it annotations locally over stdio.
- The MCP tools write inside QUARE's folder (`~/Library/Application Support/dev.quare/`), never in your project. Your agent edits the project under its own session's permissions.
- The annotation widget is added only to the Debug copy QUARE installs on your device. It never enters your source code or what you ship. Before saving a screenshot it masks password, one-time-code, card, email, phone and username fields, plus anything you tag `quare.redact`. That masking doesn't catch everything.
- The iPhone and the Mac talk through Apple's `devicectl`, by cable or over your local network.

Full policy: [getquare.com/privacy](https://getquare.com/privacy/).

## License

The files in this repository (skills, configs, docs) are MIT-licensed; see [LICENSE](LICENSE). QUARE itself, including the `quare` MCP binary inside the app, is closed-source, paid software (with a 14-day free trial) and isn't covered by this license.
