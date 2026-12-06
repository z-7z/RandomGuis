# Using Arena Hub

This page walks through the interface the way a user experiences it.

---

## 1. The shell

```
┌──────────────────────────────────────────────────────────────────────────┐
│  ▣ ARENA HUB      Home   Pages   Credits        [v4.0.0]   –   ×        │
├──────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│                              page content                                │
│                                                                          │
├──────────────────────────────────────────────────────────────────────────┤
│  ● Connected  PLAYER NAME       hints…                    60 FPS   24 ms │
└──────────────────────────────────────────────────────────────────────────┘
```

| Element | Behaviour |
|---|---|
| **Logo & wordmark** | Static brand block (`ARENA` + accent `HUB`) |
| **Home / Pages / Credits** | Segmented navigation; active tab turns accent |
| **Pages** | Opens an animated dropdown with Config, Misc, Settings |
| **v4.0.0 pill** | Build indicator |
| **– (minimise)** | Collapses the window to just the header; becomes a restore button |
| **× (close)** | Asks for confirmation, then destroys the interface |
| **Status bar** | Connection dot, player display name, live FPS, ping |

### Moving the window

Press and drag anywhere on the header. The position is kept while the session
lasts. On release the window is clamped so the header cannot be dragged fully off
screen. The footer hint explains the gesture on the Home page.

### Hiding the interface

Press `RightShift` anywhere outside a text field. The entire root frame becomes
invisible (including the watermark); press it again to bring everything back.
The key is ignored while you are typing in a TextBox.

### Minimising / closing

- **Minimise** tweens the window height from `620` to `66`, hides the page and the
  status bar, and swaps the icon. Press the restore button to return.
- **Close** opens a modal with Cancel / Close. Closing destroys the ScreenGui; run
  the script again to get a fresh instance.

---

## 2. Home

| Area | Details |
|---|---|
| Welcome block | `WELCOME TO` + accent `ARENA HUB`, short description |
| Social buttons | Discord, YouTube, TikTok — clicking copies the matching invite link and shows a toast |
| Primary actions | **Explore Config** navigates to Config; **Join Discord** copies the invite |
| Hero panel | Large `ARENA` wordmark, `2026` tag, `UPDATE V4.0`, `X10 FASTER`, `#1 FREE HUB` pill, animated controller art, three micro-stats |
| Feature cards | **CONFIG**, **MISC**, **SETTINGS** — hover lifts the card and reveals the accent border; click opens the page |
| Tip strip | Drag to move · RightShift to hide · UI-only notice |

---

## 3. Config

The profile manager. A profile stores every preference in one click.

1. Type a name in **Active profile** (the field also accepts Enter).
2. Press **Save profile** — the current accent, scale, motion, shadows and toggles
   are captured, and the profile appears on the left.
3. Click a profile row (or its arrow) to load it. The interface updates instantly.
4. Use the trash icon on a row, or **Delete profile**, to remove the selected one.
5. **Clear presets** wipes every profile after a confirmation dialog.

Toggles on this page:

| Toggle | Effect |
|---|---|
| Auto-save changes | Writes `settings.json` after every change |
| Restore settings on launch | Reads `settings.json` on the next execution |

The **Storage** card shows the exact file path, whether the executor exposes a file
API, and offers **Copy path** (clipboard) and **Clear presets**.

Without a file API the page still works: the footer changes to
*"Memory only · executor has no file API"*, and profiles last until you reload.

---

## 4. Misc

Four one-click utilities, each with a dedicated tile:

| Tile | Action |
|---|---|
| Copy Job ID | Copies `game.JobId` (`local-session` if empty) |
| Discord invite | Copies the community invite |
| Copy loader | Copies a one-line `loadstring` loader for Arena Hub |
| Test notification | Sends a sample toast so you can preview the style |

Below them, the **Keybinds & gestures** card documents `RightShift`, header dragging
and click navigation.

---

## 5. Settings

### Appearance (left card)

- **Accent color** — six swatches: Crimson `#FF202D` (default), Rose `#FF4D6D`,
  Violet `#A855F7`, Ocean `#38BDF8`, Emerald `#34D399`, Amber `#FBBF24`. Selection
  recolours buttons, borders, gradients, icons, toggles, sliders, the watermark and
  the nav indicator immediately.
- **UI scale** — `70%` to `130%` in `5%` steps, multiplied on top of the automatic
  viewport scale. The label shows the current percentage.
- **Interface animations** — enables/disables transition and hover tweens.
- **Drop shadows** — shows/hides every panel shadow.
- **Reset appearance** — restores the default accent, `100%` scale, animations and
  shadows.

### Workspace (right card)

| Toggle | Effect |
|---|---|
| Status bar | Shows/hides the bottom bar (FPS and ping included) |
| FPS counter | Shows/hides the FPS readout inside the status bar |
| Watermark | Small `ARENA HUB v4.0` badge pinned to the top-left of the screen |
| Notifications | Enables/disables toast messages |

**System** lists the build, renderer and storage mode. **Close interface** opens the
close confirmation; **Reset everything** restores every preference to factory
defaults (after confirmation).

---

## 6. Credits

- Brand hero with version, page count, library count and UI-only chips.
- Three team cards with role, description and clipboard link buttons.
- Community bar linking GitHub, Discord and YouTube (copies the URL).
- The notice explains that the interface is original and contains no game hooks.

The names, roles and links are placeholder data — edit them in `buildCredits`
(see [customization.md](customization.md#credits--community-links)).

---

## 7. Toasts

Toasts stack at the bottom-right of the window (up to three at a time, newest on
top). They fade in, slide with the stack, and disappear after ~3.4 seconds.

| Kind | Accent | Used for |
|---|---|---|
| `success` | Green | Copies, saves, loads, resets |
| `warning` | Amber | Delete, missing capability |
| `info` | Accent | Neutral information |
| `error` | Accent | Reserved for failures |

They are suppressed when *Notifications* is off or before the window exists.

---

## 8. Clipboard actions

Every "copy" action shows a toast on success. If the executor does not expose
`setclipboard`, the toast changes to *"Clipboard unavailable"* and nothing breaks.
The copied value is never transmitted anywhere.

---

## 9. Script API

```lua
local hub = getgenv().ArenaHub

hub.Version            --> "4.0.0"
hub.Pages              --> { "Home", "Config", "Misc", "Settings", "Credits" }

hub.Show("Misc")       -- navigate (animated)
hub.Toggle()           -- same as RightShift
hub.Notify("Saved", "All good")   -- custom toast
hub.Close()            -- destroy the interface
```

`Show` ignores unknown page names; `Notify` does nothing if the window is already
destroyed.

---

## 10. Practical tips

- Set the profile name **before** saving; empty names are rejected with a toast.
- If the window feels too large on a laptop screen, lower the UI scale rather than
  restarting — it applies live.
- Turn off *Animations* if your executor struggles with many tweens; all durations
  drop to ~10 ms.
- Use *Restore settings on launch* to keep your theme, or turn it off to always
  start from the factory look.
- Profiles do not contain any game data — only interface preferences.

Next: [customization.md](customization.md) · [troubleshooting.md](troubleshooting.md)
