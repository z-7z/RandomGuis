# Architecture & component reference

`src/ArenaHub.lua` is a single, self-contained script organised into nine
numbered sections. There is no loader, no require, no build step and no global
namespace pollution beyond the small public API table.

Line references below match **v4.1.0**.

---

## 1. Source map

| Section | Lines | Contents |
|---|---|---|
| `01 · Services & executor bridge` | 37–114 | Services, player/camera handles, capability probing |
| `02 · Theme, icons & fonts` | 115–202 | `Palette`, `Icons`, `fontFace`, `Faces` |
| `03 · Persistent settings store` | 203–424 | Defaults, hex helpers, `Storage.*`, profile CRUD |
| `04 · Utilities` | 425–611 | `create`, `corner`, `stroke`, `gradient`, `padding`, `tween`, `addShadow`, `textLabel`, `divider` |
| `05 · Accent / icon / shadow runtime` | 612–737 | `onAccent`, `applyAccent`, `applyShadows`, icon download + cache + `bindIcon` |
| `06 · Reusable components` | 738–1774 | `Components.*`, toasts, modal dialog |
| `07 · Application shell` | 1775–2606 | GUI parent, `buildInterface` (window, header, nav, status, watermark, dropdown, drag) |
| `08 · Pages` | 2607–4467 | `buildHome`, `buildConfig`, `buildMisc`, `buildSettings`, `buildCredits` |
| `09 · Mobile layout` | 4468–6606 | Touch detection, `computeMobileMetrics`, five mobile pages, `buildMobileShell`, `buildMobile` |
| `10 · Navigation, keys & boot` | 6609–end | `markNavigation`, `Nav.show`, `App.syncSettings`, runtime loops, shell branch in `boot` |

Shared locals declared at the top (before anything else) so every function can
reference them regardless of file order:

```lua
local App = {}          -- runtime handles (window, pageHost, guiScale, …)
local Settings = {}     -- live user preferences
local Components = {}   -- component library
local Pages = {}        -- page name → CanvasGroup
local Controls = {}     -- settings key → toggle/slider control
local Nav = {}          -- navigation state and button registry
local AccentBindings = {} -- callbacks invoked when the accent changes
local Shadows = {}      -- every shadow frame, for the visibility toggle
local IconWatchers = {} -- icon key → list of ImageLabels
local IconCache = {}    -- icon key → resolved asset string
```

---

## 2. Boot sequence

```
pcall(Storage.load)                 read HohoHub/settings.json (optional)
        │
        ├── applySnapshot(settings)  accent, scale, toggles, profile
        ▼
IS_TOUCH_DEVICE  (TouchEnabled and not KeyboardEnabled)
        │
        ├── false ──► buildInterface()        ScreenGui → Root → window
        │             buildHome()             header, nav, status bar,
        │             buildConfig()           watermark, dropdown, drag
        │             buildMisc()             five pages built eagerly,
        │             buildSettings()         hidden until navigation
        │             buildCredits()
        │
        └── true  ──► buildMobile()           full-screen shell
                      buildMobileShell()      compact header, tab bar
                      buildMobileHome()       scrolling pages
                      buildMobileConfig()
                      buildMobileMisc()
                      buildMobileSettings()
                      buildMobileCredits()
        ▼
bindNavigationAccent()
Nav.show("Home", { instant = true })
App.syncSettings()                  push Settings into every control
startRuntime()                      FPS meter, ping meter, RightShift bind, welcome toast
        ▼
getgenv().ArenaHub = { … }          public API
print("[Arena Hub] v4.1.0 …")       mode is printed as desktop or mobile
```

The whole sequence is wrapped once:

```lua
local bootOk, bootError = pcall(boot)
if not bootOk then
    warn("[Arena Hub] startup error: " .. tostring(bootError))
end
```

so a partial failure never leaves an unhandled error in the executor console.

---

## 3. Capability bridge

```lua
Executor = {
    http, writefile, readfile, isfile, isfolder, makefolder,
    getcustomasset, setclipboard, protectGui,
}
```

Resolution order:

1. `getgenv()` if it returns a table, otherwise `_G`.
2. `request` → `http_request` → `syn.request`.
3. `syn.protect_gui` if present.
4. `gethui()` → `CoreGui` → `PlayerGui` for the ScreenGui parent.

Every call site is defensive, for example:

```lua
pcall(Executor.writefile, Storage.file, encoded)
```

`Storage.available` is derived once:

```lua
Storage.available = type(Executor.readfile) == "function"
                and type(Executor.writefile) == "function"
```

That flag drives the "file API / memory only" labels in the Config and Settings
pages.

---

## 4. State model

### `Settings` (persisted)

| Key | Type | Default | Effect |
|---|---|---|---|
| `accent` | `Color3` | `#FF202D` | Theme colour, stored as hex |
| `uiScale` | number | `1` | `0.7–1.3`, multiplied by the viewport factor |
| `animations` | bool | `true` | All tween durations drop to 0.01 s when false |
| `shadows` | bool | `true` | Visibility of every registered shadow |
| `statusBar` | bool | `true` | Bottom bar visibility |
| `fps` | bool | `true` | FPS label inside the status bar |
| `notifications` | bool | `true` | Toast messages |
| `watermark` | bool | `false` | Top-left brand badge |
| `remoteIcons` | bool | `true` | Allow CDN icon downloads |
| `loadOnLaunch` | bool | `true` | Read the settings file on the next run |
| `autoSave` | bool | `true` | Write settings after every change |
| `profile` | string | `"Default"` | Active profile name |

`DEFAULT_SETTINGS` is the single source of truth; *Reset everything* copies it back
into `Settings` and re-syncs the UI.

### `App` (runtime only)

`gui`, `root`, `uiScale`, `window`, `header`, `body`, `pageHost`, `statusBar`,
`fpsLabel`, `pingLabel`, `watermark`, `modal`, `minimized`, `closeButton`,
`minimizeButton`, `restoreButton`, `indicator`, `syncSettings`, `applyScale`,
`setMinimized`, `toggleDropdown`, `closeDropdown`, `destroyed`.

### `Nav`

`buttons` (`name → { button, icon, label, active }`), `order`, `icons`,
`positions`, `indicator`, `current` (page frame), `pageName`, and `Nav.show`.

---

## 5. Accent pipeline

The accent is not a constant; it is a live value with subscribers.

```lua
local function onAccent(callback)
    table.insert(AccentBindings, callback)
    pcall(callback, Settings.accent)   -- run immediately for the current value
end

local function applyAccent(color)
    Settings.accent = color
    refreshAccentBindings()            -- every registered callback
    if Settings.autoSave then pcall(Storage.save) end
end
```

A component registers once and never needs manual updates:

```lua
onAccent(function(color)
    chip.BackgroundColor3 = color
    chipStroke.Color = color
    icon.ImageColor3 = color
end)
```

Gradients rebuild their `ColorSequence` inside the callback, which is why the hero
panels, logo tile and solid buttons stay coherent when the user picks Ocean or
Amber. Navigation highlights are refreshed through `bindNavigationAccent` →
`markNavigation(currentNavKey())`.

---

## 6. Icon pipeline

```
bindIcon(label, key)
    ├─ Image = IconCache[key] or asset.fallback or ""
    └─ register label in IconWatchers[key]  →  upgradeIcons()

upgradeIcons()  (once per batch, background task)
    for each watched key:
        downloadIcon(key)
            ├─ skip if cached / remoteIcons == false / capabilities missing
            ├─ ensure HohoHub/cache
            ├─ GET asset.url → HohoHub/cache/icon_<key>.svg (if not on disk)
            ├─ getcustomasset(path) → IconCache[key]
            └─ swap the resolved string into every watched label
```

Design decisions:

- **Progressive enhancement** — the UI paints immediately with the shipped
  fallback; icons appear as they resolve, never blocking startup.
- **Disk cache** — subsequent launches skip HTTP entirely.
- **Tint-friendly** — icons are requested white and tinted with `ImageColor3`, so a
  single asset works with every accent.
- **Failure tolerant** — all file/HTTP work happens inside `pcall`.

---

## 7. Persistence

```
HohoHub/settings.json
{
  "version": 1,
  "settings": { …12 keys, accent as "#RRGGBB"… },
  "profiles": {
    "<name>": { "savedAt": "YYYY-MM-DD HH:MM", "values": { …same 12 keys… } }
  }
}
```

- `snapshotSettings()` converts `Settings` into JSON-safe primitives.
- `applySnapshot()` validates every field (`type` checks, hex parsing, clamping)
  before writing to `Settings`, so a corrupted file cannot break the UI.
- `loadOnLaunch == false` skips applying values but still remembers the flag.
- Profiles are validated on read (`values` must be a table) and sorted
  case-insensitively for display.
- A failed read or write is silent; the UI keeps working in memory.

---

## 8. Navigation

```lua
Nav.show(name, { instant = false })
```

1. Resolve `Pages[name]`; bail out for unknown names.
2. Map subpages (`Config`/`Misc`/`Settings`) to the **Pages** tab.
3. Restore from minimised state and close the dropdown.
4. If the requested page is already active, re-tap behaviour applies: the mobile
   scroll frame animates back to `CanvasPosition = 0` and the call returns.
5. Fade/slide the previous `CanvasGroup` out (0.16 s, −14 px), then hide it.
6. Show the target, slide from +18 px and fade in (0.28 s).
7. `markNavigation(navKey)` repaints tabs. On desktop it tweens the sliding
   indicator to `325 + nav.positions[navKey] + 50`; on touch `Nav.indicator` is nil
   and the active tab simply gets an accent background (transparency `0.12`).

`navKey` resolution prefers a direct `Nav.buttons[name]` entry, which is how the
mobile shell registers all five pages as top-level tabs. Desktop keeps the
Home / Pages / Credits grouping with the dropdown fallback.

All pages are `CanvasGroup`s so a single `GroupTransparency` tween fades the whole
subtree. `newPage` falls back to a plain `Frame` if `CanvasGroup` cannot be created;
the transition code checks `page.GroupTransparency ~= nil` and simply cuts when the
fallback is in use.

---

## 9. Component reference

All components are functions on the `Components` table. Positions and sizes are in
the 960 × 620 canvas space; `AnchorPoint` defaults to `(0, 0)`.

### `Components.card(parent, props)`

| Prop | Default | Notes |
|---|---|---|
| `Position`, `Size`, `AnchorPoint` | `0,0`, `200×120`, `0,0` | |
| `Radius` | `16` | `UICorner` |
| `Color`, `Transparency` | `Palette.surface`, `0` | |
| `Stroke`, `StrokeColor`, `StrokeThickness`, `StrokeTransparency` | `true`, border, 1, 0.05 | |
| `Gradient` | `nil` | `{ colorA, colorB, rotation?, transparency? }` |
| `Shadow` | `false` | Registers a drop shadow |
| `Clip` | `false` | `ClipsDescendants` |
| `Padding` | `nil` | `{ top, right, bottom, left }` |

### `Components.icon(parent, props)`

`Icon` (key in `Icons`), `Size`, `Position`, `AnchorPoint`, `Color`, `Transparency`,
`ZIndex`. Returns the `ImageLabel`.

### `Components.iconChip(parent, props)`

Rounded accent tile with a centred icon. `Size`, `Radius`, `IconScale` (0.48),
`Transparency` (0.88), `IconColor = "white"` for a white glyph. Returns
`chip, icon`. Accent-aware automatically.

### `Components.pill(parent, props)`

`Text`, `Icon`, `IconSize`, `Width`, `Height`, `Color`, `TextColor`, `StrokeColor`,
`TextSize`. Returns `pill, label`. Accent-aware unless explicit colours are given.

### `Components.button(parent, props)`

`Text`, `Icon`, `IconSize`, `Variant = "ghost" | "solid" | "danger"`, `Width`,
`Height`, `Position`, `Radius`, `TextSize`, `Disabled`, `OnClick`. Includes hover
tween, stroke highlight and a centred ripple. `OnClick` runs in `task.spawn`.

### `Components.iconButton(parent, props)`

Square icon-only button: `Icon`, `Size`, `IconSize`, `Color`, `AccentHover`,
`OnClick`. Used for close/minimise/restore, row actions and link buttons.

### `Components.socialButton(parent, props)`

Circular-ish social shortcut with an accent hover fill. `Icon`, `Size`,
`IconSize`, `OnClick`.

### `Components.toggle(parent, props)`

`Text`, `Desc`, `Value`, `Height`, `Size`, `OnChange`. Returns a control table:

```lua
control.get()             --> boolean
control.set(value, silent) -- silent skips OnChange
control.row               --> the clickable row
```

The switch paints instantly at build time and animates afterwards. Hover softens
the row background (`0.65` → `0.4` transparency).

### `Components.slider(parent, props)`

`Text`, `Value`, `Min`, `Max`, `Step`, `Format(value)`, `Height`, `OnChange`.
Returns `{ container, get, set }`. Supports mouse and touch drag on the track and
click-to-jump.

### `Components.field(parent, props)`

Label-less text field with optional `Icon`, `Placeholder`, `Text`, `Size`,
`OnSubmit(text, enterPressed)`. Returns `container, textBox`. Focus turns the border
accent-coloured.

### `Components.sectionLabel(parent, props)`

Tiny uppercase label used for card sections: `Text`, `Position`, `Size`, `TextSize`,
`Color`.

### `Components.pageHeader(parent, props)`

Standard 52 px page header: 24 px `Title`, 11.5 px `Subtitle`, optional right-side
`Badge` pill (`BadgeIcon`, `BadgeWidth`).

### `Components.kbd(parent, props)`

Key-cap chip: `Text`, `Width`, `Position`. Used on the Misc keybind card.

### `Components.notify(props)`

Toast: `Title`, `Message`, `Kind = "success" | "warning" | "info" | "error"`,
`Duration` (3.4 s). Stack of max 3, newest at the bottom; respects
`Settings.notifications`.

### `Components.confirm(props)`

Modal overlay + dialog: `Title`, `Message`, `Icon`, `ConfirmText`, `CancelText`,
`OnConfirm`. Blocks clicks underneath (`Active = true`), animates in and is stored
on `App.modal` so only one can exist at a time.

---

## 10. Utilities

| Helper | Purpose |
|---|---|
| `create(class, props, children)` | Instance factory; defers `FontFace` so it wins over `Font`, warns on invalid props instead of erroring |
| `corner`, `stroke`, `gradient`, `padding` | Shorthand for UI modifiers |
| `shade`, `mix`, `lighter` | Colour maths used by gradients and hover states |
| `tween(instance, props, duration, style, direction)` | Central tween; honours `Settings.animations` |
| `addShadow(frame, options)` | Registered drop shadow |
| `textLabel(parent, props)` | Text defaults (transparent, Gotham, left/centre) |
| `divider(parent, position, width, color)` | 1 px separator |
| `copyText(text, label)` | Clipboard with toast + graceful failure |
| `persist()` | Debounce-free save guarded by `autoSave` |
| `controlHost(parent, position, size)` | Full-width wrapper for toggles/sliders |

---

## 11. Responsive scaling and dragging

- `computeScale()` combines the viewport factor with `Settings.uiScale` and clamps
  to the screen so the 960 × 620 canvas always fits.
- A `UIScale` on the full-screen `Root` frame applies the factor once; the window
  stays centred through its `(0.5, 0.5)` anchor.
- Dragging divides pointer deltas by the current scale before writing the window
  offset, so the window tracks the cursor at any zoom level.
- `clampWindow()` runs at drag end to keep at least 90 px of the window on screen.
- Viewport changes and `CurrentCamera` swaps re-apply the scale; there is no
  per-frame polling.

---

## 12. Mobile layout

The touch shell is its own module (`09 · Mobile layout`), not a scaled desktop
window. It shares the theme, the component library, the settings store, the accent
pipeline and the page registry, then lays everything out again for a phone.

### Metrics

```lua
local basis = math.min(viewport.X, viewport.Y)
pad    = clamp(basis / 34,  14, 34)
gap    = clamp(basis / 70,   8, 22)
body   = clamp(basis / 46,  12, 26)
small  = clamp(basis / 66,  10, 19)
title  = clamp(basis / 25,  20, 46)
touch  = clamp(basis * 0.085, 42, 84)
nav    = clamp(basis * 0.118, 56, 112)
header = clamp(basis * 0.105, 52, 104)
icon   = clamp(touch * 0.5,  16, 32)
scale  = clamp(basis / 780,   1, 1.6)
```

Everything below the shell — heading heights, card heights, switch track size,
slider height, field height, pill size — is arithmetic on those tokens, so the same
code covers a `360 × 640` phone and a `1024 × 768` tablet. Panel heights are
computed from the same expressions used to place their children, so cards always
end exactly after their last element.

### Shell anatomy

| Layer | Details |
|---|---|
| `Window` | Fills the viewport minus `margin` on each side (`margin = clamp(basis * 0.02, 4, 16)`), radius `radius`, header + page host + tab bar |
| `Header` | Logo chip, `ARENA` + `HUB` wordmark, `MOBILE EDITION` kicker, hairline rule, status pill (FPS + ping) and close button — no drag, no minimise |
| `PageHost` | `UDim2.new(1, 0, 1, -(header + nav))`, holds the five `CanvasGroup` pages |
| `NavBar` | `nav` px tall, centred `NavInner` capped at `720 px`, five equal `TextButton`s |
| `Watermark` | Optional `ARENA HUB v4.1.0` pill sitting just above the tab bar |

### Pages and scrolling

`mobilePage(name)` returns the `CanvasGroup` from `newPage` plus a child
`ScrollingFrame`:

```lua
CanvasSize = UDim2.new(0, 0, 0, 0)
AutomaticCanvasSize = Enum.AutomaticSize.Y
ScrollingDirection = Enum.ScrollingDirection.Y
ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
```

Children are stacked by a `UIListLayout` (`SortOrder = LayoutOrder`, `Padding = gap`),
and horizontal padding grows on wide screens so the column never exceeds `720 px`:

```lua
local contentWidth = math.min(viewport.X * 0.94, 720)
local sideInset = math.max(pad, floor((viewport.X - contentWidth) / 2))
```

The scroll frame of each page is registered in `Mobile.scrolls[name]`; `Nav.show`
uses it to animate back to the top when the user re-taps the active tab.

### Overlays

- Toasts clamp to `App.window.AbsoluteSize.X - 32` (min `240`, max `460`) and are
  inset above the tab bar through `App.toastInset = nav + gap`.
- The confirmation dialog clamps to `windowWidth - 40` (min `280`, max `440`) and
  splits its buttons from the same width, so it never overflows a phone.
- `App.mobile = true` is what those shared components read; desktop behaviour is
  untouched when it is `false`.

### Differences from desktop

- No `UIScale` node, no window dragging, no minimise state, no dropdown.
- No UI-scale slider: typography already follows the viewport (`ADAPTIVE` row).
- `Nav.indicator` is `nil`; active tabs use a background tint instead of a sliding
  underline. `markNavigation` handles both cases.
- `RightShift` still toggles the root if a bluetooth keyboard is attached, but the
  primary exit is the close button.

---

## 13. Background activity

| Task | Cadence | Cleanup |
|---|---|---|
| FPS meter | Every frame, commits every 0.5 s | Disconnects when `App.gui.Parent` is nil |
| Ping meter | 2 s (`Stats.Network.ServerStatsItem["Data Ping"]`) | Loop exits with the GUI |
| Controller float | 2.1 s tween loop | Stops when the label is destroyed |
| Ring pulse | 2.4 s tween loop | Stops when the frames are destroyed |
| Icon upgrade | One batch, 0.03 s between files | Ends after the pass |
| Toast lifetime | Per toast | Removes itself and re-stacks the others |

---

## 14. API surface

```lua
getgenv().ArenaHub = {
    Version = "4.1.0",
    Pages = { "Home", "Config", "Misc", "Settings", "Credits" },
    Show = function(name) … end,
    Toggle = function() … end,
    Close = function() … end,
    Notify = function(title, message) … end,
}
```

Nothing else is written to the global environment. `protect_gui` is applied to the
ScreenGui when available.

---

## 15. Verification performed for this release

- Lua 5.1 grammar parse of the complete file (no unsupported syntax).
- Execution against a mocked Roblox API surface: instance tree creation, tweens,
  events, file API, JSON encoding/decoding, navigation across all five pages,
  toggles, sliders, profile save/load/delete, clipboard actions, minimise/restore
  and the close flow.
- Layout audit of every page at the 960 × 620 desktop canvas to confirm no element
  exceeds its container or overlaps a sibling.
- Mobile shell rendered through the same mock at `390 × 844`, `360 × 640` and
  `1024 × 768`: every card fits its computed height, tab bar clears the safe area,
  page scrolls reach the last element and no text overlaps artwork.
- Touch navigation exercised end to end: five tab taps, re-tap scroll-to-top,
  profile save, toast creation and the close-confirmation cancel path.
