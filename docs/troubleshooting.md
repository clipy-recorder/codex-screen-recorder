# Troubleshooting

Start here. It checks your Clipy key, the connection to the Clipy app and local mode, and prints a fix for
anything that is missing:

```bash
npx -y @clipy/cli@latest doctor
```

With no Clipy account (`--skill-only`), run `npx -y @clipy/cli@latest doctor --local` instead. The full
`doctor` shows `FAIL auth` without an account, which is expected.

## Installing

**"Node.js 18.17.0 or later is needed"**
Install or update Node.js from [nodejs.org](https://nodejs.org). On a Mac: `brew install node`. On Windows:
`winget install OpenJS.NodeJS.LTS`. Open a new terminal afterwards.

**"The Codex CLI was not found on your PATH"**
Install the Codex CLI first ([Codex CLI docs](https://developers.openai.com/codex/cli)) and check that
`codex --version` works in the same terminal. Or install just the skill with `--skill-only`, which doesn't
need the Codex CLI on your PATH.

**The sign-in hangs, or `curl | bash` doesn't wait for me**
The installer hands the sign-in step your terminal even when piped. If your terminal doesn't allow that, run
it from a file:

```bash
curl -fsSL https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.sh -o install.sh
bash install.sh
```

**Codex doesn't seem to know about Clipy**
Start a new Codex session after installing. Check that the skill is in place at
`~/.codex/skills/clipy/SKILL.md` (or under `$CODEX_HOME` if you set it), and that the MCP server is listed:

```bash
codex mcp list
```

**"an existing Clipy MCP entry uses a different command"**
An older Clipy entry is in your Codex config. Clipy's setup prints the exact fix; it is
`codex mcp remove clipy`, then run the installer again.

## Recording

**Codex says it can't record my Windows screen**
It can, through the Clipy Windows app. The Clipy skill in @clipy/cli 0.21.0 and earlier wrongly says Windows
has no real-screen path for agents, so Codex may believe it. Keep the Clipy app open and tell Codex:

> Use `clipy session start --local --source mac-screen --mic`. It records through the Clipy app on Windows too.

(`mac-screen` means "through the Clipy desktop app" on both systems.) Once a newer @clipy/cli is out, re-run the
installer to update the skill and the reminder isn't needed.

**"Clipy is not open"**
Codex records your real screen through the Clipy app on a Mac or Windows PC. Open the Clipy app (or Clipy Local) and try again.
The first time, Clipy asks whether AI agents may start recordings; allow it once.

**The recording has no voice in it**
Recordings an agent starts leave the microphone off unless you ask. Say "record my screen and my mic".

**Mac: black recording**
Allow Clipy under **System Settings → Privacy & Security → Screen Recording**, then quit and reopen Clipy.

**"speech_engine_required" on a local recording**
On-device transcription needs a one-time download: `npx -y @clipy/cli@latest speech install` (about 35 MB),
and for video files a speech model: `npx -y @clipy/cli@latest models download english-fast` (about 104 MB).

## Videos

**"no_captions" for a YouTube or Loom video**
The video has no usable captions. If the error lists other languages, ask Codex to retry with that
language (`--language es`). Otherwise give it a caption file (`--transcript video.vtt`).

## Still stuck?

[Open an issue in the Clipy repo](https://github.com/clipy-recorder/clipy/issues/new/choose) with the output
of `npx -y @clipy/cli@latest doctor`. Problems with the installers in this repo can go in
[this repo's issues](https://github.com/clipy-recorder/codex-screen-recorder/issues).
