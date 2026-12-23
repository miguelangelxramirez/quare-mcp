# Install QUARE's MCP server (instructions for an agent)

You are a coding agent (Claude Code, Codex CLI or Antigravity CLI) and the user asked you to install QUARE's MCP server. If they asked you to set up QUARE for their app, or QUARE isn't on this Mac yet, use [agent.md](https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/agent.md) instead: it covers the app too, and QUARE's own window adds the server and the skill. Follow these steps in order. Run each check yourself. Stop and tell the user when a step says so. Do not improvise around a failed step.

QUARE is a macOS app. Its MCP server is a binary **inside** the app:

```text
/Applications/QUARE.app/Contents/Helpers/quare mcp     (stdio)
```

You do not download or install the server itself. It ships with the app.

## 1. Check the Mac

```sh
sw_vers -productVersion
```

The version must be 15.6 or higher, and the Mac must have Apple silicon (`sysctl -n hw.optional.arm64` prints `1`). If not, stop and say which one is missing.

## 2. Check that QUARE is installed

```sh
test -x /Applications/QUARE.app/Contents/Helpers/quare && echo found || echo missing
```

If it prints `missing`, ask the user which they prefer:

- you install it: follow [agent.md](https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/agent.md) from the start. It downloads QUARE from its GitHub release and verifies it, and only after their OK. Do not download it any other way.
- they install it: they get it from https://getquare.com, put it in `/Applications` and open it once. Stop here until they have.

## 3. Prefer QUARE's own setup

Tell the user, in one line: QUARE connects Claude Code, Codex or Antigravity by itself in its setup window (the **Connect agent** step) as soon as it finds the desktop app or the CLI. That route also adds what these steps can't: Claude Code hooks, so an open session hears about new sends, and Codex approval for QUARE's tools.

If the user still wants you to do it, continue. Do only the section for the agent you are (`claude`, `codex` or `agy`), unless the user asked for more.

## 4a. Claude Code

Check first:

```sh
claude mcp get quare
```

- If it shows `Command: /Applications/QUARE.app/Contents/Helpers/quare` and `Args: mcp`, the server is already set up. Skip to the skill.
- If a `quare` server exists with anything else, stop and show the user what is there. Do not remove it without their OK.
- If it says there is no server named `quare`, add it:

```sh
claude mcp add --scope user quare -- /Applications/QUARE.app/Contents/Helpers/quare mcp
```

Skill (gives the `/quare` command):

```sh
test -e ~/.claude/skills/quare/SKILL.md && echo exists || echo absent
```

If it prints `exists`, leave the file alone. QUARE manages it. If it prints `absent`:

```sh
mkdir -p ~/.claude/skills/quare
curl -fsSL https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/skills/quare/SKILL.md \
  -o ~/.claude/skills/quare/SKILL.md
```

## 4b. Codex CLI

Check first:

```sh
codex mcp get quare --json
```

- If `transport.command` is `/Applications/QUARE.app/Contents/Helpers/quare` and `transport.args` is `["mcp"]`, the server is already set up. Skip to the skill.
- If a `quare` server exists with anything else, stop and show the user what is there.
- If it says no server named `quare` was found, add it:

```sh
codex mcp add quare -- /Applications/QUARE.app/Contents/Helpers/quare mcp
```

Skill (gives the `$quare` command):

```sh
test -e ~/.agents/skills/quare/SKILL.md && echo exists || echo absent
```

If it prints `exists`, leave the file alone. If it prints `absent`:

```sh
mkdir -p ~/.agents/skills/quare
curl -fsSL https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/codex/skills/quare/SKILL.md \
  -o ~/.agents/skills/quare/SKILL.md
```

## 4c. Antigravity CLI

Needs QUARE 1.0.7 or later. Check first:

```sh
agy mcp list
```

- If the `quare` row shows `/Applications/QUARE.app/Contents/Helpers/quare mcp` and is enabled, the server is already set up. Skip to the skill.
- If a `quare` server exists with anything else, stop and show the user what is there. `agy mcp add` would overwrite it.
- If there is no `quare` row, add it:

```sh
agy mcp add quare -- /Applications/QUARE.app/Contents/Helpers/quare mcp
```

Skill: Antigravity reads the same file as Codex, `~/.agents/skills/quare/SKILL.md`. Follow the skill steps in 4b. In Antigravity the command is `/quare`.

## 5. Verify

Run `claude mcp get quare`, `codex mcp get quare --json` or `agy mcp list` again and confirm it points at the path above. Do not start `quare mcp` by hand. Your agent starts it.

## 6. Tell the user

In two or three short lines:

- what you added (server, skill)
- that they need a new session, or a restart of the current one, to load it
- that in their project's session they type `/quare` (Claude Code, Antigravity) or `$quare` (Codex), which adds the project to QUARE if it isn't there yet (they can also add it in QUARE on the Mac), and that QUARE then installs the app on their iPhone or a Simulator
- Antigravity only: QUARE starts it by itself on each send once they click **Connect** in Settings › Agent, which also allows the tools a send needs. Without that, Antigravity may stop before QUARE's tools run

## Rules

- Do not edit `~/.claude/settings.json` hooks or `~/.codex/config.toml` approvals by hand. QUARE's own setup manages those.
- Do not touch the user's iOS project as part of this install. QUARE adds nothing to it.
- To remove the server and skill later: `claude mcp remove quare -s user`, `codex mcp remove quare`, `agy mcp remove quare`, then delete `~/.claude/skills/quare` and `~/.agents/skills/quare`.
