# Troubleshooting

Every symptom below includes the fastest check and a fix. Start with the console:
Arena Hub always prints either

```
[Arena Hub] v4.1.0 initialised · 5 pages · desktop layout · UI-only build
[Arena Hub] v4.1.0 initialised · 5 pages · mobile layout · UI-only build
```

or

```
[Arena Hub] startup error: <reason>
```

---

## Quick diagnostics

```lua
-- 1. Did the API get published?
print(getgenv().ArenaHub)

-- 2. Force a toast (proves the window exists)
getgenv().ArenaHub.Notify("Test", "Hello")

-- 3. Jump between pages
getgenv().ArenaHub.Show("Settings")

-- 4. Inspect the executor capabilities the script detected
print(typeof(writefile), typeof(readfile), typeof(getcustomasset), typeof(request))
```

---

## Interface

| Symptom | Cause | Fix |
|---|---|---|
| Nothing appears after executing | Script truncated while copying | Re-copy the entire `src/ArenaHub.lua`; the file ends with the `pcall(boot)` block |
| Nothing appears, no console output | Executor swallowed the script or the editor ran only a selection | Run the full file; check the executor's own console |
| `startup error: …` | Environment is missing a Roblox API (very old executor) | Update the executor; report the error text |
| GUI appears behind the game UI | Executor limits GUI layering | The script prefers `gethui()` / CoreGui; if your executor forces PlayerGui, raise `DisplayOrder` in `buildInterface` |
| Window is off-screen | Dragged away on a previous run | Re-execute the script; the window respawns centred |
| Window is too small/large | Viewport scale + UI scale | Settings → UI scale, or change the divisors in `computeScale()` |
| Interface overlaps the Roblox topbar | `IgnoreGuiInset` is enabled | Intentional; move the window by dragging the header |
| Text looks different from the screenshots | Font family unavailable in this client | Expected fallback to Gotham/Code, see `Faces` |

---

## Navigation

| Symptom | Cause | Fix |
|---|---|---|
| Tab does not switch pages | A modal is open and blocking input | Press Cancel or `Confirm` to close it |
| Clicking **Pages** does nothing | Dropdown is already open and you clicked outside | Click the tab again |
| Feature card does nothing | The card's target page was renamed | Keep the `cards[].Page` values in sync with `Pages` keys |
| Page content is invisible after a fast double-click | Transition hides the previous page after the new one appears | Transitions are 0.16 s; wait a moment or set `animations = false` |
| Everything is invisible but the window is there | `RightShift` was pressed | Press `RightShift` again, or `ArenaHub.Toggle()` |
| Escape does not close the dropdown | Not bound by design | Click the Pages tab or anywhere outside the menu |

---

## Icons

| Symptom | Cause | Fix |
|---|---|---|
| Icons are blank squares | Executor lacks `getcustomasset` or HTTP | See below; the rest of the UI is unaffected |
| Some icons load, others do not | A specific Iconify request failed | Re-execute to retry; delete `HohoHub/cache` to force fresh downloads |
| Icons are solid black/red blocks | SVG rasterised without transparency | Replace the URL with a PNG asset or an uploaded `rbxassetid://` |
| Icons are invisible on a dark accent | Tint equals background | Accent tinting is intentional; use white `IconColor = "white"` variants |
| Slow first launch | Downloading ~30 SVGs sequentially | Icons are cached after the first run; subsequent launches are instant |

**If the executor cannot fetch icons at all**, either upload your own images and add
`fallback = "rbxassetid://…"` to each `Icons` entry, or set:

```json
"remoteIcons": false
```

…in `HohoHub/settings.json` to skip the download pass entirely.

---

## Profiles & settings

| Symptom | Cause | Fix |
|---|---|---|
| "Memory only · executor has no file API" | No `readfile`/`writefile` | Normal for limited executors; presets last one session |
| Settings not restored on launch | *Restore settings on launch* is off, or the file is unreadable | Enable the toggle in Config; verify `HohoHub/settings.json` exists |
| Save button says "Cannot save profile" | The name field is empty | Type a name first (spaces are trimmed) |
| Deleted profile comes back | A previous save wrote it again (auto-save on) | Delete, then check the file content |
| Settings file corrupted | Manual edit with invalid JSON | The script silently ignores it and starts with defaults; delete the file |
| Profile loads but colours look unchanged | Custom accent not equal to any swatch | Swatch ring only lights up for the six presets; the theme still applies |

Schema reference: [usage.md §8](usage.md) and [architecture.md §7](architecture.md).

---

## Clipboard

| Symptom | Fix |
|---|---|
| Toast: "Clipboard unavailable"  | The executor does not expose `setclipboard`. Nothing else is affected. |
| Copied text is empty | `game.JobId` is empty in some environments; the tile falls back to `local-session` |

---

## Status bar

| Symptom | Cause |
|---|---|
| `-- FPS` never updates | The FPS meter only runs while the GUI is alive; check the connection in `startRuntime` |
| `-- ms` never updates | `Stats.Network.ServerStatsItem["Data Ping"]` is unavailable in this environment |
| FPS is hidden | Settings → FPS counter is off |
| Status bar disappeared | Settings → Status bar is off (turn it back on from Settings) |

---

## Touch / mobile

| Symptom | Check | Fix |
|---|---|---|
| Desktop window appears on a phone | Console must say `mobile layout` | The shell needs `TouchEnabled = true` **and** `KeyboardEnabled = false`; with a bluetooth keyboard attached the script keeps the desktop shell |
| Page cannot scroll | The executor must support `AutomaticCanvasSize` | Set `CanvasSize` manually in `mobilePage` if your client is old |
| Bottom bar overlaps content | The page host is `1, -(header + nav)` | Lower `M.nav` or add `M.gap` to the scroll padding |
| Text feels small on a very wide tablet | Metrics clamp at `touch 84`, `body 26` | Raise the clamps in `computeMobileMetrics()` |
| No UI scale slider | Mobile shows `ADAPTIVE` by design | Tune the metric clamps instead; profiles saved on desktop still load |
| Toast sits under the tab bar | `App.toastInset` is `nav + gap` | If you resize the bar, update `App.toastInset` in `buildMobileShell` |
| Re-tap does not scroll to top | Only mobile pages register `Mobile.scrolls` | Desktop pages have no scroll frame |

---

## Keybind

| Symptom | Cause | Fix |
|---|---|---|
| `RightShift` does nothing while typing | Key events are ignored when the input is processed by a TextBox | Click outside the field first |
| `RightShift` conflicts with the game | The game uses it for something | Change `Enum.KeyCode.RightShift` in `startRuntime` |
| `RightShift` does nothing at all | Another script consumed the key, or the interface was closed | Re-execute; change the keybind |

---

## Close / minimise

| Symptom | Fix |
|---|---|
| Confirm dialog does not close | Click Cancel; the overlay blocks the rest of the UI by design |
| Window collapsed and will not restore | The restore button replaces the minimise button at the same position |
| Interface closed and cannot be reopened | Run the script again; there is no hidden tray icon |

---

## Executor-specific notes

- **SVG support** — a few executors can download files but cannot rasterise SVG.
  Upload PNGs and update the `Icons` table in that case.
- **`game:HttpGet` blocked** — use a direct paste instead of the loader.
- **CoreGui blocked** — the script falls back to `PlayerGui`; set
  `IgnoreGuiInset = false` if the window sits under the Roblox topbar.
- **Protected GUIs** — when `syn.protect_gui` is available it is applied so common
  screenshot/UI cleaners leave the window alone.

---

## Performance

The interface builds ~700 instances and uses a handful of long-lived tweens.

- Turn off *Interface animations* to collapse every duration to 10 ms.
- Turn off *Drop shadows* to remove the layered shadow frames.
- The FPS/ping meters are the only per-frame/per-2-second work.
- Icon downloads happen once and are cached on disk.

If the executor lags on open, it is usually the icon batch on first launch, not the
UI construction.

---

## Reset everything

```lua
getgenv().ArenaHub.Close()          -- remove the UI
-- then delete the folder:
-- HohoHub/settings.json
-- HohoHub/cache/
```

Re-execute the script for a factory-fresh interface.
