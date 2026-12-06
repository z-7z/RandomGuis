# Installation

Arena Hub is a **single-file** script. There is no build step, no module folder to
upload and no external library to install.

- Script: [`../src/ArenaHub.lua`](../src/ArenaHub.lua)
- Version: `4.0.0`

---

## 1. Requirements

| Requirement | Needed for | Notes |
|---|---|---|
| Roblox executor | Running the script | Any client that supports `Instance.new`, `TweenService`, `UserInputService`, `CanvasGroup` |
| `writefile` + `getcustomasset` + HTTP (`request` / `http_request`) | Icon artwork | Icons are cached once in `HohoHub/cache/` |
| `readfile` + `writefile` | Saved profiles / settings | Without it, presets stay in memory for the session |
| `gethui` *or* CoreGui access | Preferred GUI parent | Falls back to `PlayerGui` automatically |
| `syn.protect_gui` | Optional | Detected and used when available |

None of these are hard requirements: every capability is probed, and every call is
wrapped in `pcall`. The dashboard will still render without the optional ones.

---

## 2. Run it

### Option A — paste

1. Open `src/ArenaHub.lua`.
2. Select **all** of it and copy.
3. Paste into your executor's editor.
4. Execute.

The interface appears in the centre of the screen. The window is re-created (and
the previous instance removed) if the script is executed again.

### Option B — loader

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/z-7z/RandomGuis/main/HohoHub/src/ArenaHub.lua"))()
```

- Replace `main` with your working branch if you are reviewing a pull request.
- The URL must serve the raw file. GitHub's `blob` page will not work.
- If your executor blocks `game:HttpGet`, host the file elsewhere and point the
  loader at that URL.

---

## 3. What happens on launch

1. **Capabilities** are probed (`request`, `writefile`, `getcustomasset`, …).
2. `HohoHub/settings.json` is read, if it exists and *Restore settings on launch*
   was enabled. Settings are applied **before** the UI is built, so there is no
   visible "theme flash".
3. The `ArenaHub` ScreenGui is created in `gethui()`, CoreGui, or `PlayerGui` (in
   that order of preference).
4. The shell is built: window, header, navigation, status bar, watermark, then all
   five pages.
5. Icons are resolved progressively: cached files are used immediately, missing
   ones are downloaded in a background task and swapped into place.
6. A welcome toast appears after one second.

If something goes wrong, the console prints:

```
[Arena Hub] v4.0.0 initialised · 5 pages · UI-only build
```

or

```
[Arena Hub] startup error: <reason>
```

---

## 4. Folder layout created at runtime

| Path | Purpose |
|---|---|
| `HohoHub/settings.json` | Settings + saved profiles |
| `HohoHub/cache/icon_<key>.svg` | Downloaded icon artwork |

Both are relative to your executor's workspace folder. If the executor exposes
`isfolder` / `makefolder` they are created automatically; otherwise the file write
itself often creates the parent folder.

To wipe everything, delete the `HohoHub` folder and re-execute the script.

---

## 5. Icons

Icons use the public Iconify API:

```
https://api.iconify.design/lucide:settings.svg?color=%23ffffff&height=64
```

The SVG is downloaded as **white**, saved to `HohoHub/cache/`, converted with
`getcustomasset`, and tinted in-engine with `ImageColor3`. That is why icons follow
the accent colour when you change it.

**If icons are blank:**

1. Confirm your executor exposes `writefile`, `getcustomasset` and HTTP.
2. Open the console after launch and look for HTTP errors.
3. Check `HohoHub/cache/` — if the folder is empty, downloads are being blocked.
4. Some executors cannot rasterise SVG. Upload PNG versions of your icons and
   replace the `url` entries in the `Icons` table (see
   [customization.md](customization.md#swapping-the-icon-set)).
5. Set `remoteIcons = false` in `settings.json` to skip downloads entirely; the
   interface still works, only the artwork is absent.

Detailed asset table: [assets.md](assets.md).

---

## 6. Updating

1. Delete or replace `src/ArenaHub.lua` with the new version.
2. Re-execute. The old GUI is destroyed automatically.
3. Keep `HohoHub/settings.json` to preserve your theme and profiles — the schema is
   forward compatible.

---

## 7. Removing

- Click the close button (confirmation dialog) or call `getgenv().ArenaHub.Close()`.
- Delete `HohoHub/settings.json` and the `HohoHub` folder if you also want to remove
  saved data.

Reloading the game removes the interface; only the settings file persists.

---

## 8. Compatibility checklist

| Situation | Behaviour |
|---|---|
| Executor without file API | UI works, presets are session-only, storage card says "memory only" |
| Executor without `getcustomasset` | UI works, icons remain blank |
| `gethui` unavailable | Attaches to CoreGui, then PlayerGui |
| Mobile / touch | Touch dragging, tapping and slider dragging are supported |
| Small viewport | Automatic `UIScale` keeps the window on screen (clamped) |
| Re-execution | Previous `ArenaHub` ScreenGui is destroyed first |

Next: [usage.md](usage.md) · [troubleshooting.md](troubleshooting.md)
