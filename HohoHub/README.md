# ARENA HUB — Premium LuaU Interface

> A complete, professional Roblox executor dashboard built from scratch with pure LuaU.
> Dark gaming aesthetic, crimson accents, five functional pages, zero UI libraries.

<p align="center">
  <img src="assets/hero-gamepad.png" alt="Arena Hub hero artwork" width="720">
</p>

---

## Overview

**Arena Hub** is a standalone LuaU script that renders a premium dashboard inside a
Roblox executor. It was designed as an original interface inspired by the visual
language of modern game-hub landing pages: deep black canvas, crimson highlights,
thin bordered cards, generous spacing and restrained motion.

Everything is created manually with `Instance.new` — no Orion, Rayfield, Linoria,
Fluent, Kavo or any other UI library. There is no game-specific code, no exploit
logic and no remote calls: this build is **UI-only** by design.

| | |
|---|---|
| **Version** | `4.1.0` |
| **Language** | Pure LuaU (compatible with Lua 5.1 syntax) |
| **Dependencies** | None |
| **Pages** | Home · Config · Misc · Settings · Credits |
| **Canvas** | `960 × 620` desktop space, responsive `UIScale` |
| **Touch layout** | Dedicated phone/tablet shell with a bottom tab bar |
| **Persistence** | Optional JSON file through the executor file API |
| **Icons** | 41 Iconify CDN icons, tinted at runtime |
| **Toggle key** | `RightShift` |

---

## Highlights

- **Premium dashboard shell** — rounded window, hairline accent border, layered
  drop shadows, header wordmark, segmented navigation, status bar and watermark.
- **Five real pages** with their own layout: hero landing page, profile manager,
  clipboard utilities, live theme settings and a credits screen.
- **Working navigation** — animated page transitions, moving nav indicator,
  "Pages" dropdown and clickable feature cards.
- **Truly functional settings** — six accent presets recolour the entire interface
  live, motion/shadow toggles, FPS counter, watermark and more. The desktop shell
  exposes a UI-scale slider; touch devices use adaptive typography instead.
- **Phone and tablet layout** — touch devices automatically get a full-screen shell
  with a compact header, scrolling pages, larger tap targets and a five-tab bottom
  bar, while desktop keeps the floating 960 × 620 window.
- **Profiles** — save, load and delete configuration presets that remember the
  accent, scale, toggles and interface preferences.
- **Robust by construction** — every executor capability is probed and every call
  is wrapped in `pcall`, so a missing function degrades gracefully instead of
  breaking the interface.
- **No emojis, no text-glyph icons** — all iconography is real `ImageLabel` art
  loaded from public CDN URLs.

---

## Quick start

1. Copy the full contents of [`src/ArenaHub.lua`](src/ArenaHub.lua).
2. Paste it into your executor's script editor and execute.
3. The dashboard opens in the centre of your screen. Press `RightShift` to hide it.

On a phone or tablet the same script detects the touch device and boots the mobile
shell instead: full-screen layout, scrolling pages and a five-tab bar along the
bottom edge. Nothing to configure — the desktop window is simply not created.

One-line loader (host the script at the URL you trust):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/z-7z/RandomGuis/main/HohoHub/src/ArenaHub.lua"))()
```

> The loader above points at the `main` branch. While you are testing a feature
> branch, replace `main` with that branch name, or use your own raw URL.

---

## Pages

| Page | What it contains |
|---|---|
| **Home** | Welcome block, social shortcuts, promotional hero panel, three feature cards (Config / Misc / Settings), quick-tip strip |
| **Config** | Saved profile list with empty state, load/delete actions, profile name field, auto-save and restore-on-launch toggles, storage panel with copy path and clear-all |
| **Misc** | Copy Job ID, copy Discord invite, copy loader, notification tester, full keybind reference |
| **Settings** | Accent swatches, animation and shadow toggles, status bar / FPS / watermark / notification switches, system info, reset and close actions (desktop also gets a UI scale slider) |
| **Credits** | Brand hero, team cards with links, community/source bar and UI-only notice |

Navigation notes:

- The **Home**, **Pages** and **Credits** tabs live in the header. `Pages` opens a
  dropdown for **Config**, **Misc** and **Settings**.
- The three cards on the Home page are shortcuts to the matching pages.
- The active tab is highlighted in the accent colour and the indicator slides
  underneath it.
- On touch devices the three tabs are replaced by a five-tab bar (Home, Config,
  Misc, Settings, Credits) pinned to the bottom of the screen.

---

## Controls

| Input | Action |
|---|---|
| `RightShift` | Show / hide the whole interface |
| Drag the header | Move the window (clamped to the viewport) |
| Click a tab / card | Navigate with a slide + fade transition |
| Minimise button | Collapse the window to the header |
| Close button | Confirmation dialog, then removes the interface |
| Accent swatch | Recolours every accent-driven element instantly |
| UI scale slider | `70% – 130%` on top of the automatic viewport scale (desktop only) |
| Swipe a page | Scroll the active page on touch devices |
| Bottom tab | Jump straight to a page on touch devices |

---

## Files

```
HohoHub/
├── README.md                  ← you are here
├── src/
│   └── ArenaHub.lua           ← the complete standalone script (no build step)
├── assets/
│   └── hero-gamepad.png       ← promotional artwork (optional, for docs/launch posts)
└── docs/
    ├── installation.md        ← executor setup, loader, asset pipeline
    ├── usage.md               ← every page and control explained
    ├── customization.md       ← rebrand, retheme, add pages
    ├── architecture.md        ← source map, components API, data flow
    ├── assets.md              ← palette, fonts and the full icon URL table
    ├── troubleshooting.md     ← symptoms → fixes
    ├── CHANGELOG.md           ← version history
    └── README.ar.md           ← دليل عربي مختصر
```

---

## Requirements

- A Roblox executor with a working `Instance.new`, `TweenService` and
  `UserInputService` (any modern client).
- **For icons:** the executor must expose `writefile`, `getcustomasset` and an HTTP
  function (`request` / `http_request`). Icons are downloaded once, cached in
  `HohoHub/cache/` and reused on later launches. Without these capabilities the
  interface still loads and works — only the icon artwork is missing.
- **For profiles:** `readfile` + `writefile`. Without them presets live in memory
  for the current session.

Full details in [`docs/installation.md`](docs/installation.md).

---

## Configuration at a glance

Everything is stored in `HohoHub/settings.json`:

```json
{
  "version": 1,
  "settings": {
    "accent": "#FF202D",
    "uiScale": 1,
    "animations": true,
    "shadows": true,
    "statusBar": true,
    "fps": true,
    "notifications": true,
    "watermark": false,
    "remoteIcons": true,
    "loadOnLaunch": true,
    "autoSave": true,
    "profile": "Default"
  },
  "profiles": {
    "Night Ops": { "savedAt": "2026-12-06 21:35", "values": { "...": "..." } }
  }
}
```

Delete the file (or disable *Restore settings on launch*) to return to factory
defaults on the next run.

---

## Script API

The script exposes a small global API for yourself or for other scripts:

```lua
local hub = getgenv().ArenaHub

hub.Show("Settings")            -- navigate to a page
hub.Toggle()                    -- hide / show the interface
hub.Notify("Title", "Message")  -- send a toast
hub.Close()                     -- destroy the interface
print(hub.Version)              -- "4.1.0"
```

---

## Documentation

- [Installation & executor setup](docs/installation.md)
- [Using the interface](docs/usage.md)
- [Customization & rebranding](docs/customization.md)
- [Architecture & component reference](docs/architecture.md)
- [Palette, fonts & icon URLs](docs/assets.md)
- [Troubleshooting](docs/troubleshooting.md)
- [دليل عربي مختصر](docs/README.ar.md)

---

## Design notes

The reference layout is honoured, not copied: a dark dashboard with a top
navigation, a welcome block, a promotional hero panel and three large feature
cards. The wording, logo, illustration, component proportions and colour system
are original.

- Background `#111111`, deep surface `#0C0C0D`
- Accent `#FF202D` with a darker `#960E18` gradient stop
- Surfaces `#171718` / `#1E1E20`, borders `#2E2E32`
- Type: Montserrat (display), Gotham SSm (body), Roboto Mono (numeric)
- Every radius, gap and text size lives on a 2 px grid

The full token list is in [`docs/assets.md`](docs/assets.md).

---

## License & fair use

The source is published for educational and personal use within this repository.
It contains no third-party code, no obfuscation and no game hooks. The bundled
hero illustration is an original AI-generated asset created for this project.
Icons are provided by the open-source [Lucide](https://lucide.dev) and
[Simple Icons](https://simpleicons.org) sets through the [Iconify](https://iconify.design)
API. Download or use of icons remains subject to their respective licenses.

Roblox and the Roblox logo are trademarks of Roblox Corporation. This project is
not affiliated with or endorsed by Roblox.

---

## نبذة سريعة (العربية)

**Arena Hub** واجهة احترافية كاملة بلغة LuaU تعمل داخل منفّذ Roblox (Executor)
دون الحاجة إلى Roblox Studio أو أي مكتبة واجهات جاهزة.

- الملف الأساسي: `HohoHub/src/ArenaHub.lua` — انسخه كاملًا والصقه في المنفّذ.
- خمس صفحات: الرئيسية، الإعدادات المحفوظة، الأدوات، تفضيلات الواجهة، الحقوق.
- السحب من الشريط العلوي لتحريك النافذة، و`RightShift` لإخفاء الواجهة وإظهارها.
- يمكنك تغيير اللون الأساسي ومقياس الواجهة فورًا من صفحة **Settings**.
- الواجهة لا تلمس اللعبة إطلاقًا: لا وظائف غش ولا تعديل على gameplay.

الدليل العربي الكامل: [`docs/README.ar.md`](docs/README.ar.md).
