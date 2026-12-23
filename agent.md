# Set up QUARE for this app (instructions for an agent)

You are a coding agent (Claude Code or Claude Desktop, Codex, Antigravity) and the person asked you to set up QUARE for the iOS app in this folder. Read this whole file first, as plain text (`curl -fsSL https://getquare.com/agent`), not a summary of it. Then follow the steps in order. When a step says stop, stop and tell the person why in one or two lines. Don't work around a failed step.

QUARE is a Mac app. The person opens their own app on their iPhone or in the Simulator, circles what looks wrong and writes a note. You get all the notes, fix them in the project, and QUARE builds and installs the result on the same device, where the person accepts it or sends it back.

## What you can and can't do

You do, after one yes:

- check the Mac and the project
- download QUARE from its GitHub release, verify it and copy it to `/Applications`
- add QUARE's MCP server and skill to the agent you are
- open QUARE

The person does:

- finish the setup window in QUARE: approve one macOS permission (**Approve automatic pickup**) and any folder access macOS asks for
- on a real iPhone: connect it, unlock it, tap **Trust** and turn on Developer Mode. A Simulator needs none of this
- open their app, annotate and press Send. **The 14-day trial starts with that first send**, not now

You never use `sudo`, replace a QUARE that is already installed, remove a quarantine attribute, turn off Gatekeeper, type a password, or click a macOS permission for the person. You don't change the project either: QUARE needs no SDK and no files in it.

## 1. Check, without changing anything

Run this from the project folder. It downloads the script to a temporary folder. It does not run it.

```sh
QUARE_SETUP="$(mktemp -d)/setup-quare.sh"
curl -fsSL https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/scripts/setup-quare.sh -o "$QUARE_SETUP"
echo "$QUARE_SETUP"
echo "deb8c0c747b3a25c7a957c0e9961f64c269b3352042a799aa8b52b4c748d70a8  $QUARE_SETUP" | shasum -a 256 -c -
cat "$QUARE_SETUP"
```

If the checksum line doesn't end in `OK`, stop: the script isn't the one these instructions were written for. Then read it. If it does anything this file doesn't describe, stop and say so. The repository is `miguelangelxramirez/quare-mcp`, with an `x` in the middle: that spelling is right. Note the path it printed: shell variables may not survive to your next command, so write the path out below.

Run this check on its own, not joined to other commands, so the permission the person sees is easy to read:

```sh
bash <path>/setup-quare.sh --dry-run --project "$PWD"
```

It checks macOS 15.6 or later, Apple silicon, Xcode with its license accepted, an Xcode project with an iOS app in the folder, and whether QUARE is already installed. If QUARE is missing, it also prints the exact file it would download. It downloads and copies nothing.

- `STOP:` → give the person that reason and what to do about it, and end here. If it suggests a command that creates the `ios` folder or the Xcode project, that changes their project: offer it as a separate question.
- `note  found …, but can't tell if it builds an iOS app` → look at the project yourself. Go on only if it has an iOS app target.
- `QUARE … is already installed` → skip step 3.

If your sandbox blocks the network or a folder outside the project, ask for that permission the normal way. That applies to every step.

## 2. Ask once

Tell the person what you found and what you will do, in their language, and wait for a yes. Something like:

> This Mac and this project are ready for QUARE. With your OK I will:
> 1. download QUARE [version] ([size] MB) from its GitHub release, check its SHA-256 and its developer signature, and copy it to /Applications
> 2. add its MCP server and its skill to [agent], for all your projects
> 3. open QUARE
>
> I won't change your project. QUARE is a paid app: 14 days free with no card, starting with your first send, then $8 a month, or $39 the first year and $59 a year after that. What it sends and doesn't: https://getquare.com/privacy/
>
> Go ahead?

Leave out what is already done. Asking you to set up QUARE is not this yes: they haven't seen the list yet. If they say no, stop. Your client may still show its own permission prompts.

## 3. Install the app

```sh
bash <path>/setup-quare.sh --install --project "$PWD"
```

It downloads the DMG, compares its size and SHA-256 with the ones GitHub publishes for that release, and checks that the app is `com.quare.app`, signed by the developer team `2BYX29N42C`, unmodified and accepted by Gatekeeper. Only then does it copy it, and it checks the copy again. On `STOP:` nothing was installed: give the reason and end here. Don't download QUARE from anywhere else.

A file downloaded with `curl` doesn't get macOS's quarantine attribute, so macOS won't show its "downloaded from the internet" question when QUARE opens. That is why the script asks Gatekeeper itself.

## 4. Connect the agent you are

Follow **only your section of step 4** in [install.md](https://raw.githubusercontent.com/miguelangelxramirez/quare-mcp/main/install.md): 4a Claude Code, 4b Codex, 4c Antigravity. It adds the MCP server and the skill, and says what to do if there is already one. Skip its other steps.

If your command (`claude`, `codex` or `agy`) isn't found, for example in a desktop app without the CLI, skip this step. QUARE connects the agent itself in its setup window.

## 5. Open QUARE

```sh
open /Applications/QUARE.app
```

## 6. Add the project

If you already have the tool `quare_app_add` in this session, call it now with `folder` set to the project's absolute path and `from_command: true`: the person asked for it with their yes. If it answers with a question (which app, which scheme), ask the person and call it again with their choice.

If you don't have it, which is normal right after step 4 because MCP servers load when a session starts, the person adds it. Give them the exact folder path. Don't start `quare mcp` by hand, and don't run `quare app add` yourself: QUARE refuses it from an agent.

## 7. Tell the person what is left

Say what you did, then these steps, in their language. Fill in the folder. Keep **Connect agent** even if step 4 worked: it also adds what step 4 can't, such as hooks and tool approvals. Leave out **Add your app** only if step 6 added it.

> QUARE is open. In its window:
> 1. **Connect agent**: choose [agent]
> 2. **Add your app**: choose [project folder]
> 3. Choose your iPhone or a Simulator and press **Install on iPhone** or **Install on Simulator**. The first build can take a few minutes
> 4. **Approve automatic pickup** when macOS asks
>
> Then the first thing to try: open **your app** (not QUARE) on that iPhone or Simulator and tap the small QUARE tab at the edge of the screen. Circle something, write what you want and press Send. That first send starts your 14 days.

Also tell them:

- If they'd rather stay in the chat: open a new session in this project and type `/quare` (Claude Code, Antigravity) or `$quare` (Codex). It adds the project and offers to install it. Automatic pickup is still approved in QUARE's window.
- To see it work before using their own app: **Try with a demo app** in the same window. It needs a Simulator and doesn't start the trial.

Don't say the app is installed on their device, or that everything is ready, until you have seen it. In a new session you can check with `quare_status`.

## If something fails

`/Applications/QUARE.app/Contents/Helpers/quare doctor --repo "<project folder>"` only reads. It checks Xcode, the agent connection and the project. Help: https://getquare.com/support/ or hello@getquare.com.

To undo it: **Uninstall…** in QUARE's Settings removes the app, the server and the skill. The person's project is not touched.
