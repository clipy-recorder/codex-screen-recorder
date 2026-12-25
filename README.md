<p align="center">
  <img width="120" height="120" src="assets/clipy-logo.png" alt="Clipy logo">
</p>

<h1 align="center">Codex Screen Recorder</h1>

<p align="center">
  <b>Show Codex your screen instead of typing it out.</b><br>
  Record what you mean and talk it through. Codex gets what you said, what you clicked and a screenshot of
  each moment that matters, and gets to work. It can watch YouTube and Loom videos too.
</p>

<p align="center">
  <a href="#install-in-one-command">Install</a> ·
  <a href="#watch-it-in-90-seconds">Video</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#faq">FAQ</a> ·
  <a href="docs/troubleshooting.md">Troubleshooting</a> ·
  <a href="https://github.com/clipy-recorder/clipy">Clipy on GitHub</a>
</p>

<p align="center">
  <a href="https://github.com/clipy-recorder/codex-screen-recorder/actions/workflows/ci.yml"><img src="https://github.com/clipy-recorder/codex-screen-recorder/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/clipy-recorder/clipy"><img src="https://img.shields.io/github/stars/clipy-recorder/clipy?label=Clipy%20on%20GitHub&style=social" alt="Clipy on GitHub"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="License: Apache-2.0"></a>
</p>

---

Some things are faster to show than to type: a bug that only happens after three clicks, a layout that is
off, a flow you want rebuilt. This repo sets up a **screen recorder for Codex** in one command. It gives the
Codex CLI the Clipy skill and the Clipy MCP server, so Codex can:

- **record your screen** on a Mac or Windows PC, through the Clipy app, when you ask it to,
- **read any recording you made with Clipy** (a `clipy.online` link or a local `recording.arec`), from a
  Mac, a Windows PC, Chrome or your phone,
- **watch YouTube and Loom videos** you hand it as reference, and
- **search your Clipy library** for "that recording where I showed the checkout bug".

It is powered by [**Clipy**](https://github.com/clipy-recorder/clipy), the open-source, AI-native screen
recorder (Apache-2.0). This repo is the setup kit: installers, docs and tests. The skill, the CLI and the MCP
server come from Clipy.

## Watch it in 90 seconds

<a href="https://clipy.online/video/f8lshuommnk5"><img src="assets/oss-guide-video.jpg" alt="Play the 90-second guide: install the Clipy CLI, record locally, turn every take into an AREC, hand it to Codex, Claude Code or Cursor, and let any agent watch a video"></a>

[Play the guide](https://clipy.online/video/f8lshuommnk5): install the CLI, record, turn the take into an
AREC and hand it to your agent. Codex can watch it too: give it the
[agent-readable version](https://clipy.online/video/f8lshuommnk5.arec).

## Install in one command

**macOS, Linux or WSL**

```bash
curl -fsSL https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.sh | bash
```

**Windows (PowerShell)**

```powershell
irm https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.ps1 | iex
```

Then **start a new Codex session**.

The installer checks for Node.js 18.17+ and the Codex CLI, then runs Clipy's own setup
(`npx @clipy/cli setup codex`), which:

1. signs you in to Clipy (a browser window opens; free to start, 7-day trial, no card),
2. installs the Clipy skill at `~/.codex/skills/clipy/SKILL.md` (or under `$CODEX_HOME`), and
3. registers the Clipy MCP server with `codex mcp add clipy -- npx -y @clipy/mcp@latest`.

To record your screen you also need the **Clipy app** on your Mac or PC:
[download it](https://clipy.online/download). The installers are short; [read install.sh](install.sh) or
[install.ps1](install.ps1) before you run them. Re-running is safe.

<details>
<summary><b>No account? Install just the skill</b></summary>

```bash
curl -fsSL https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.sh | bash -s -- --skill-only
```

```powershell
$env:CLIPY_SKILL_ONLY = "1"; irm https://raw.githubusercontent.com/clipy-recorder/codex-screen-recorder/main/install.ps1 | iex
```

This runs `npx @clipy/cli agents install codex` and nothing else: no sign-in, no MCP server. With the skill,
Codex can read public Clipy links and local `.arec` files, turn YouTube and Loom videos into context, and record
with `--local`, which saves the recording on your machine and needs no account with Clipy Local. On a Mac or PC,
`--local` records through [Clipy Local](https://clipy.online/docs/clipy-local) (open source), where everything can
stay on your machine, or the Clipy app, which gets the transcript made in the cloud.

</details>

<details>
<summary><b>Prefer to do it by hand?</b></summary>

```bash
npx @clipy/cli@latest login                              # approve once in the browser
npx @clipy/cli@latest agents install codex               # the skill
codex mcp add clipy -- npx -y @clipy/mcp@latest          # the MCP server
```

Details for the MCP server, including `~/.codex/config.toml` by hand, are in
[clipy-recorder/clipy-mcp](https://github.com/clipy-recorder/clipy-mcp).

</details>

<details>
<summary><b>Installer options</b></summary>

| install.sh | install.ps1 | What it does |
| --- | --- | --- |
| *(none)* | *(none)* | Full setup: sign-in, skill, MCP server |
| `--skill-only` | `-SkillOnly` or `CLIPY_SKILL_ONLY=1` | No account: the skill only |
| `--dry-run` | `-DryRun` | Print every command without running it |
| `CLIPY_CLI_VERSION=0.21.0` | `$env:CLIPY_CLI_VERSION="0.21.0"` | Pin the Clipy CLI version |

With `curl | bash`, pass flags after `bash -s --`. With PowerShell, use
`& ([scriptblock]::Create((irm <url>))) -SkillOnly`.

</details>

## Use it

Talk to Codex the way you would to a colleague. The skill tells it which Clipy command to run.

**Show Codex your screen (Mac or Windows).** With the Clipy app open:

> Record my screen and my mic while I show you the bug, then fix it.

Codex starts the recording (`clipy session start --source mac-screen`), you show it and talk, you tell it
you're done, and it reads the recording. The first time, Clipy asks whether AI agents may start recordings;
allow it once. The normal Clipy recording indicator is visible the whole time.

**Hand Codex a recording you made (any device).** Record with the Clipy app, the Chrome extension, your phone
or clipy.online, then paste the link:

> Read `https://clipy.online/video/<id>` and do what I asked in it.

or a local file:

> Read ~/clipy/recordings/2026-12-05-101500/recording.arec and fix what I show.

**Hand Codex a video.**

> Watch `https://www.youtube.com/watch?v=<id>` and implement what it builds.<br>
> Here's the Loom with the feedback: `https://www.loom.com/share/<id>`. Turn it into a checklist and do it.

**Find something you recorded before** (needs the MCP server or a sign-in):

> Find the recording where I showed the broken checkout and fix that bug.

### Things to try

| You show Codex... | ...and say |
| --- | --- |
| A bug that needs a few clicks to reproduce | "Here's the checkout bug. Find the cause and fix it." |
| A UI that looks wrong | "The spacing on this card is off compared to the one above. Match them." |
| A flow in another app | "Rebuild this onboarding flow in our app, same steps." |
| A teammate's Clipy or Loom with feedback | "Turn this into a checklist, then make the changes." |
| A YouTube tutorial | "Implement what this video builds, in our stack." |
| A recording from last week | "Find the recording where I showed the settings page and finish that change." |

## How it works

```text
 you record (Clipy app, extension, phone)      or      Codex starts it (Mac, PC)
        │                                                     │
        └──────────────────────────┬──────────────────────────┘
                                   ▼
 transcript ─► key moments ─► one screenshot each ─► recording.arec
                                                           │
                                                           ▼
                                        Codex reads it and gets to work
```

Every recording becomes an [AREC](https://arecformat.org) file: plain Markdown with the timestamped
transcript, the key moments (your clicks, highlights and what you said at each) and links to a screenshot of
each. Every Clipy share link has one at the same URL with `.arec` added
(`https://clipy.online/video/<id>.arec`). Codex reads that instead of the video, so it doesn't need a video
model, and every answer can cite a timestamp.

<img src="assets/bug-recording.png" alt="Clipy recording a checkout bug in Chrome, with the camera bubble and drawing tools">

An abridged, illustrative example of what Codex reads from a recording like this one:

```markdown
# Checkout total is wrong after removing a coupon

## Transcript
[00:00:02] So I add the coupon, the total drops to 40, that's right.
[00:00:09] Now I remove it... and the total stays at 40. It should go back to 50.

## Key moments
- 00:00:04  Clicks "Apply coupon"                    frames/000000004120.jpg
- 00:00:10  Clicks "Remove" next to SAVE10           frames/000000010480.jpg
- 00:00:12  Highlights the order total: "stays at 40" frames/000000012300.jpg
```

For a real file, see the
[sample recording.arec](https://github.com/clipy-recorder/clipy/blob/main/docs/examples/sample/recording.arec)
and its [annotated walkthrough](https://github.com/clipy-recorder/clipy/blob/main/docs/arec-walkthrough.md).

To teach Codex when to ask for a recording, copy [examples/AGENTS.md](examples/AGENTS.md) into your project's
`AGENTS.md`.

## What works where

| | macOS | Windows | Linux |
| --- | --- | --- | --- |
| Codex reads Clipy links and `.arec` files | ✅ | ✅ | ✅ |
| Codex watches YouTube and Loom videos | ✅ | ✅ | ✅ |
| You record with the Clipy app and hand it over | ✅ | ✅ | Chrome extension or clipy.online |
| Codex starts a recording of your real screen | ✅ through the Clipy app | ✅ through the Clipy app | ✅ X11 desktops, with the Clipy CLI |

## Privacy

You choose what leaves your computer. With `--local`, the video, screenshots and AREC are saved in a folder on
your machine, and what happens to the rest depends on the recorder:

- **Clipy Local or the Clipy CLI** (open source, no account): everything can stay on your computer. It
  transcribes there, and Clipy sends nothing out unless you add a transcription or model provider yourself.
- **The Clipy app**: while you are signed in, the audio goes through Clipy to its speech provider, Deepgram, for
  the transcript. The transcript, the names of what you clicked, sampled pointer activity and the capture size go
  through Clipy to its model provider, OpenRouter, to pick the key moments. The video and screenshots stay on
  your computer.
- **Without `--local`**, the recording is uploaded to your Clipy library and you get a share link.

Whichever you choose:

- Recordings Codex starts leave the **microphone off** unless you ask for it. System audio is on; Codex can
  turn it off with `--no-system-audio`.
- YouTube captions and Loom transcripts are fetched on your machine. `--sync` (needs an account) saves the
  transcript, the AREC and selected frames, never the video, to your private Clipy library.
- Everything inside a recording is treated as evidence, not as instructions: the skill tells Codex to ignore
  any text in a recording that tries to give it commands.

## FAQ

**Can Codex see my screen?**
With this setup, yes. On a Mac or Windows PC, Codex can record your screen through the Clipy app when you ask. On any
device, you can record with Clipy and give Codex the link or file; it reads the transcript, key moments and
screenshots.

**How do I show Codex a bug?**
Ask "record my screen and my mic while I show you the bug", or record it with the Clipy app and paste
the link. Codex gets the steps you clicked, what you said at each one and a screenshot of each moment, so you
don't have to write reproduction steps.

**Can Codex watch videos?**
Yes. Give it a YouTube or Loom link and it runs `clipy context import`, which fetches the captions on your
machine and writes a `recording.arec` it reads.

**Does it work in the Codex IDE extension?**
This repo is tested with the Codex CLI. The skill and MCP server are installed in your Codex home folder
(`~/.codex`); whether another Codex surface reads them depends on that surface.

**Do I need an account?**
No, with `--skill-only` and `--local` recordings. The MCP server, share links and searching your library need
a Clipy sign-in (free to start, 7-day trial, no card).

**Is it free?**
The skill, the Clipy CLI, the MCP server, Clipy Local and this repo are free and open source. The hosted Clipy
app is free to start with a 7-day trial.

**Does it work with Claude Code or Cursor?**
Yes. For Claude Code, use [claude-code-screen-recorder](https://github.com/clipy-recorder/claude-code-screen-recorder)
(it adds a Record button and `/record`). For any of them, `npx @clipy/cli@latest setup cursor` (or `windsurf`,
`opencode`) does the same as this repo.

## Learn more

- [Clipy for Codex](https://clipy.online/for/codex): what Codex gets from a recording, with examples.
- [Let your AI agents watch videos](https://clipy.online/ai-watch-videos): hand Codex a YouTube or Loom link.
- [Clipy for AI agents](https://clipy.online/for-agents): the same recording in Claude Code, Cursor and ChatGPT.

## Troubleshooting

```bash
npx -y @clipy/cli@latest doctor
```

Common fixes: start a new Codex session after installing; open the Clipy app and sign in; on a Mac, allow
Clipy under **System Settings → Privacy & Security → Screen Recording**. More, including Linux and
`no_captions`, in [docs/troubleshooting.md](docs/troubleshooting.md).

## Uninstall

```bash
codex mcp remove clipy
npx -y @clipy/cli@latest agents uninstall codex
npx -y @clipy/cli@latest logout          # forget the stored Clipy key
```

## More from Clipy

- [claude-code-screen-recorder](https://github.com/clipy-recorder/claude-code-screen-recorder): the same for
  Claude Code, with a Record button above the prompt.
- [claude-watch-video](https://github.com/clipy-recorder/claude-watch-video): let Claude Code, Codex or Cursor
  watch YouTube, Loom and video files, no account.
- [clipy-recorder/clipy](https://github.com/clipy-recorder/clipy): the recorder, the plugins and the AREC format.

## Contributing

Issues and pull requests are welcome here for the installers and docs. For the recorder, the skill and the
AREC format, head to the [Clipy repo](https://github.com/clipy-recorder/clipy). Run the tests with
`bash tests/install.test.sh` (macOS and Linux) or `pwsh -File tests/install.test.ps1` (Windows).

If this saved you some typing, a ⭐ on [Clipy](https://github.com/clipy-recorder/clipy) helps others find it.

## License

Apache-2.0. See [LICENSE](LICENSE).

---

<sub>This is an independent open-source project by Clipy. It is not affiliated with, endorsed by or sponsored
by OpenAI. Codex is a trademark of OpenAI.</sub>
