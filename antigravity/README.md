# QUARE for Antigravity

Circle a UI bug inside your own iOS app, on an iPhone or in the Simulator, and work on it in Antigravity. QUARE builds and installs the new version, and you compare before and after.

This plugin adds the `/quare` skill and the entry for QUARE's local MCP server. **It needs the QUARE Mac app, which is paid: free for 14 days with no card, then $8 a month, or $39 the first year and $59 a year after that.** The server is a program inside the app, so without QUARE the plugin does nothing.

## You need

- A Mac with Apple silicon, macOS 15.6 or later, and Xcode
- [QUARE](https://getquare.com) 1.0.7 or later in `/Applications`, opened once
- An iOS app you can build. SwiftUI, UIKit, Flutter, React Native and Expo projects work
- An iPhone on iOS 17 or later, or a Simulator

## Set it up

QUARE can connect Antigravity CLI by itself, in the **Connect agent** step of its setup window. **If it already did, you don't need this plugin.** Use one or the other: with both, Antigravity gets the same server twice, and there are two `/quare` skills.

To use the plugin from a copy of this repository:

```sh
git clone https://github.com/miguelangelxramirez/quare-mcp
agy plugin install ./quare-mcp/antigravity
```

## Use it

1. In QUARE, add your app and install its Debug copy on the iPhone or Simulator.
2. In your app, circle what looks wrong, write a note and send it.
3. Open Antigravity in your project folder and type `/quare`. With the app's own setup (**Connect** in Settings › Agent), QUARE starts Antigravity by itself when you send.
4. When every note has an answer, QUARE builds and installs the app. Accept the fix or send it back.

You can also ask in your own words:

- "Review my QUARE notes"
- "What's pending in QUARE?"
- "Install my app in the Simulator with QUARE"

No project at hand? QUARE includes a sample app for the Simulator, and trying it doesn't start the 14 days.

## What it runs and what it changes

- It starts one local program over stdio: `/Applications/QUARE.app/Contents/Helpers/quare mcp`. This program is closed source. The files in this folder are MIT.
- It has no hooks, background processes or permission rules. Antigravity asks before QUARE's tools run, unless you choose to always allow them.
- The agent edits your project under your Antigravity permissions. QUARE's tools don't write in your project, and the skill tells the agent not to build, install, commit or push.
- QUARE keeps your notes and screenshots on your Mac and iPhone. Antigravity sends what it reads, including those screenshots, to its model provider, as it does with the rest of your project.
- The QUARE app sends anonymous usage statistics. They are on by default and you can turn them off in Settings › General › Privacy. They never include your code, prompts, notes, screenshots or app names. See the [privacy policy](https://getquare.com/privacy/).

## If something fails

- **The server doesn't start:** check that QUARE is in `/Applications` and open it once.
- **Anything else:** run `/Applications/QUARE.app/Contents/Helpers/quare doctor` in Terminal. It only reads.
- **Help:** [getquare.com/support](https://getquare.com/support/) or hello@getquare.com
