<p align="center">
  <a href="templates/README.md"><img src="docs/img/readme/banner-en.jpg" alt="ReelsLab: type your content, pick a style, AI codes the scene and renders a 9:16 video" width="100%"></a>
</p>

<p align="center"><b>English</b> · <a href="README.vi.md">Tiếng Việt</a></p>

<p align="center">
  <a href="templates/README.md"><img alt="Browse the 145 styles in the gallery" src="https://img.shields.io/badge/browse_styles-gallery_%28145%29-ff4f6d?style=for-the-badge"></a>
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/license-MIT-a46bff?style=for-the-badge"></a>
  <img alt="Node 22+" src="https://img.shields.io/badge/node-22%2B-3c873a?style=for-the-badge&logo=node.js&logoColor=white">
  <img alt="MCP ready" src="https://img.shields.io/badge/MCP-ready-111?style=for-the-badge">
</p>

<p align="center">
  <b>ReelsLab</b> turns a piece of text into a 1080×1920 vertical video in one of 100+ visual styles, with new styles added every week.<br>
  No stock footage and no drag-and-drop templates. The AI reads a written description of the style and <b>codes a brand-new HTML/SVG/WebGL scene</b> for your content. Then it renders an MP4 with music, sound effects and an English or Vietnamese voice-over.
</p>

<p align="center">
  <img src="docs/img/readme/demo.webp" alt="Six videos made with ReelsLab: black hole, ten materials, risograph poster, nacre desert, PS1 low-poly game, long-exposure light trails" width="100%">
  <br><sub>Black hole · Ten materials · Risograph poster · Nacre desert · PS1 low-poly game · Long-exposure light trails</sub>
  <br><sub>New motion samples: <a href="docs/img/styles/145.webp">145 Split-flap departure board</a> · <a href="docs/img/styles/146.webp">146 Strata of memory</a></sub>
</p>

---

## What it does

|  |  |
|---|---|
| 🎬 **100+ styles** | Faceless explainers, ads and mixed-media: cosmic shaders, low-poly 3D, paper cut-outs, 8-bit pixel art, risograph, terminal UIs… Each style is a text file (palette, fonts, layout, beat-by-beat timing), not a video. |
| ✍️ **AI writes the scene** | Claude writes a fresh scene for every piece of content, then checks its own preview frames and fixes what it sees. A **Rewrite script** button fits your text into the style's slots. |
| 🔊 **Sound included** | 6 music styles and ~30 sound effects, all synthesized and synced to the motion. English voices come from Kokoro and Vietnamese voices from VieNeu, both running locally with edge-tts as fallback. Mixed to −14 LUFS. Swap music or voice without re-rendering the picture. |
| 🧩 **Many styles at once** | Turn on **Pick multiple**, choose up to 12 styles, type your content once: one video per style (also `POST /api/jobs/batch`, `--template 009,045`, MCP `templateIds`). |
| 🤖 **Built for AI agents** | MCP server, CLI and REST. Claude, Codex or any agent can create a video, submit a scene, preview, render, schedule, and drop the MP4 into a Google Drive folder. |
| ⏱️ **3 seconds to 10 minutes** | Type `90` or `1:30`. Long videos are split into scenes, and every frame is a pure function of time, so renders are deterministic. |
| 🔤 **Typography that holds up** | 25 font families with full Vietnamese diacritics. Missing glyphs, overflowing text and tiny type are flagged before rendering. |
| ✂️ **Edit your own footage** (beta) | Drop in a talking-head clip you filmed and pick an edit style: ReelsLab transcribes it (Whisper large-v3, Vietnamese), lets Claude cut the pauses, false starts and retakes, then adds word-timed captions, punch-in zooms, a 9:16 reframe that follows your face, your music ducked under your voice and sound effects, mixed to −14 LUFS. Revise in plain words ("cut the first 3 seconds", "fewer zooms") without re-analysing. One-time setup: `node edit/setup.mjs` (Python 3.10–3.12, ~6 GB with the speech model). UI tab, `node cli.mjs edit`, REST `/api/edits`, MCP `edit_video`. |

## Style library

<p align="center">
  <a href="templates/README.md"><img src="docs/img/readme/mau.jpg" alt="Grid of ReelsLab styles" width="100%"></a>
  <br><sub>Every style has been test-rendered with ReelsLab itself. Click to browse all 145 styles with preview thumbnails and EN/VI guidance in <a href="templates/README.md">templates/README.md</a>.</sub>
</p>

## Install

> **Private repository (`genrang123/reelslab`):** there is no published GitHub release yet. On the target machine, sign in with [GitHub CLI](https://cli.github.com/) (`gh auth login` and `gh auth setup-git`) or configure Git credentials with access to `genrang123/reelslab` before cloning or running the Windows installer.

### Windows: one file, double-click

1. Make sure Git can access the private repository (either existing Git credentials such as Git Credential Manager, or `gh auth login` followed by `gh auth setup-git`).
2. Double-click [`ReelsLab-Setup.cmd`](install/windows/ReelsLab-Setup.cmd). When `install.ps1` is next to it, it runs that file; when run standalone, it fetches `install.ps1` from `genrang123/reelslab` (`main`) via authenticated `gh api` (falling back to the raw GitHub URL if the repo is public) and validates the downloaded script before executing. Even when launched from a local checkout, the managed setup clones or updates from `https://github.com/genrang123/reelslab.git`, not your uncommitted working tree.
3. The installer checks for and installs what is missing through `winget`: **Node 22+**, **ffmpeg**, **Google Chrome**, **Git** (anything already there is skipped). Fresh installs go into `%LOCALAPPDATA%\ReelsLab\app` (or a custom `-InstallDir`); an existing LumReels install stays in `%LOCALAPPDATA%\LumReels\app` so existing absolute media paths in `jobs/` and `edits/` keep working. It then runs `npm install`, adds a **ReelsLab** shortcut to the Desktop and Start Menu, and opens the app.
4. On first launch the **System check** screen opens: paste an Anthropic key or sign in to Claude Code, then click **Make your first video**.

Or clone with authorized `gh` and run the Windows installer script directly in PowerShell:

```powershell
gh auth login
gh auth setup-git
gh repo clone genrang123/reelslab ReelsLab
powershell -ExecutionPolicy Bypass -File .\ReelsLab\install\windows\install.ps1
```

- No admin rights needed when a package has a per-user build (`winget --scope user`); Node and Chrome may ask for admin once.
- By default, the installer pulls from `https://github.com/genrang123/reelslab.git` using your Git credentials (or `gh auth setup-git`): it picks the **latest ReelsLab release tag** (`v*`, `> v0.3.0`), or falls back to the default branch (`main`) with a warning when no matching tag exists yet. Pin another version with `-Ref v0.4.0` (tag, commit or branch), or install committed code from a local Git repo with `-Repo <path> -Ref <commit>` (uncommitted changes are never copied). To launch this checkout directly, run `npm install && npm start` (or `install/windows/start.cmd` after `npm install`).
- Safe to re-run: an existing install updates in place and runs `npm install`. Check only, install nothing: `ReelsLab-Setup.cmd -DryRun`.
- Log: `%LOCALAPPDATA%\ReelsLab\install.log`. No `winget` on the machine: install **App Installer** from the Microsoft Store and run it again.
- Uninstall: from your actual app folder (`%LOCALAPPDATA%\ReelsLab\app` for fresh installs, `%LOCALAPPDATA%\LumReels\app` if kept in the legacy location for absolute media paths, or your custom `-InstallDir`), run `powershell -ExecutionPolicy Bypass -File ./install/windows/uninstall.ps1`. Rendered videos move to `~/.reelslab/backup-…` (or `~/.lumreels/backup-…` on legacy setups); keys and voices stay unless you add `-Purge` (custom `-InstallDir` folders are left for manual removal).

**For maintainers:** the GitHub installer only sees a new ReelsLab release once a `v*` tag (`> v0.3.0`) exists on `genrang123/reelslab`. To release: bump `version` in `package.json`, commit to `main`, then
`git tag -a v0.4.0 -m "ReelsLab 0.4.0" && git push origin v0.4.0`. Use `vX.Y.Z` (the installer sorts by version, so `v0.10.0` beats `v0.9.0`).

### Manual install (macOS, Linux, or by hand on Windows)

You need **Node 22+**, **ffmpeg** and **Google Chrome**. With an authorized [GitHub CLI](https://cli.github.com/) (`gh auth login`), clone the private repository's `main` branch and start the app:

```bash
gh repo clone genrang123/reelslab ReelsLab
cd ReelsLab
npm install      # copies three/gsap and 25 font families
npm start        # opens http://127.0.0.1:4400
```

Or with credentialed Git (for example after `gh auth setup-git` or Git Credential Manager):

```bash
git clone https://github.com/genrang123/reelslab.git ReelsLab
cd ReelsLab
npm install
npm start
```

Already in a local ReelsLab checkout? Skip the clone and run `npm install && npm start` directly in this folder (on Windows, you can also run `install/windows/start.cmd` after `npm install`).

`npm start` checks GitHub for a newer version first and offers to update (`git pull` + `npm install` when dependencies changed). The UI also shows a banner when an update is available. Skip with `REELSLAB_SKIP_UPDATE=1`, auto-accept with `REELSLAB_AUTO_UPDATE=1`.

Pick a style, type your content, choose length, music and voice, then hit **Create video**. The web UI is in Vietnamese for now; the API, CLI and MCP tools work with content in any language.

<p align="center"><img src="docs/img/ui-luoi-mau.png" alt="ReelsLab UI: style grid on the left; content, length and audio on the right" width="88%"></p>

**Which AI writes the scenes?** ReelsLab picks the first one available:

1. `api`: an Anthropic key (see below).
2. `claude`: [Claude Code](https://claude.com/claude-code) installed and signed in (`claude auth login`).
3. `agent`: neither, so the job waits for an outside agent to submit the scene over MCP/REST, then renders it.

If the Anthropic key is wrong or revoked (401/403) and Claude Code is available, an *Auto* job switches to Claude Code; otherwise the job fails with a plain message on how to fix it.

**Anthropic key.** Paste it in the app: **System check** → *Paste your Anthropic key* → **Save and check** (the app calls `GET /v1/models`, which costs no tokens, and tells you whether the key works). The key is stored in `~/.reelslab/credentials.json` (move it with `REELSLAB_HOME`), readable only by your account (Windows `icacls`, macOS/Linux `chmod 600`), never written to the repo's `.env`, and never shown in logs or the UI beyond its last 4 characters. When several sources exist, ReelsLab uses:

1. the key set in the app (`~/.reelslab/credentials.json`);
2. the process environment variable `ANTHROPIC_API_KEY`;
3. `ANTHROPIC_API_KEY` in the `.env` file in the ReelsLab folder.

**Remove key from app** falls back to 2 or 3 if present. Changing the key in the app takes effect immediately, no restart.

**System check** (`GET /api/doctor`) lists Node, ffmpeg, Chrome, free disk space, an AI scene writer (required) and the API key, Claude Code, voices, Git, Ollama (optional), each with a fix. It opens by itself on first launch when something required is missing; once everything required is there and you have no videos yet, a **Make your first video** card appears (template 009, vertical 9:16, 10 seconds, sample text included) that builds with one click.

**Voice-over** is optional. Music and sound effects need nothing extra.

```bash
pip install kokoro soundfile   # English voices, runs locally
pip install vieneu             # Vietnamese voices, runs locally
pip install edge-tts           # online fallback for both
```

## Connect an AI agent

```jsonc
// claude_desktop_config.json, .mcp.json, or any MCP client config
{
  "mcpServers": {
    "reelslab": { "command": "node", "args": ["/path/to/ReelsLab/mcp/server.mjs"] }
  }
}
```

Tools include `list_templates`, `rewrite_script`, `create_video`, `submit_scene`, `preview_job`, `render_job` and `set_audio`. Try asking your agent: *"Every morning at 7, take the latest news, make a 30-second video in style 009 and put it in my Drive."*

```bash
node cli.mjs make --template 009 --content script.txt --duration 30 --at 2026-12-01T07:00
node cli.mjs make --template 009 --content script.txt --ratio 16:9   # 9:16 (default) · 16:9 · 4:3 · 3:4
```

## How it works

```
content + style ──► PROMPT (style guidance + scene-authoring rules)
                     │
                     ▼
          AI writes scene/index.html ──► 16-frame preview + font check ──► AI fixes
                     │
                     ▼
   HyperFrames (headless Chrome) renders 1080×1920 @ 30fps ──► mix music · SFX · voice ──► out.mp4
```

Each scene is an HTML page that declares `VideoScene.define({ duration, render(t) })`. Every frame is a pure function of `t`, so DOM, SVG, Canvas, WebGL shaders and Three.js all render frame-exact.

## Docs

The detailed docs are in Vietnamese for now. Machine translation handles them well, and the code and CLI flags are self-explanatory.

| | |
|---|---|
| [docs/CHI-TIET.md](docs/CHI-TIET.md) | `.env` options, job lifecycle, full CLI/REST/MCP reference, folder layout, audio, **adding a new style** |
| [docs/HUONG-DAN-KET-NOI-AGENT.md](docs/HUONG-DAN-KET-NOI-AGENT.md) | Connecting Claude, ChatGPT/Codex, scheduling, Google Drive export (with screenshots) |
| [engine/AUTHORING.md](engine/AUTHORING.md) | Scene-authoring rules for the AI (or for you) |
| [templates/GUIDANCE-SPEC.md](templates/GUIDANCE-SPEC.md) | The 12-section format for describing a style |

## License

[MIT](LICENSE). Rendering by [HyperFrames](https://www.npmjs.com/package/hyperframes) (Apache-2.0); fonts under OFL; English TTS by [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M) (Apache-2.0). The repo ships no reference videos. Each style is only a written description, and all on-screen text comes from your content. Third-party licenses: [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

<p align="center"><sub>Made by Lumtek · Vietnam</sub></p>
