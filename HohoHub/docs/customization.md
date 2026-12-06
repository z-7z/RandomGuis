# Customization & rebranding

The script is deliberately written as flat, ordered sections so you can edit it
without hunting through a framework. This guide maps every common change to the
place in `src/ArenaHub.lua` where it lives.

> Line numbers shift as you edit; use the section banners (`-- 02 · THEME…`) and the
> function names below.

---

## 1. Colour palette

Section **02 · THEME, ICONS & FONTS** starts with the `Palette` table:

```lua
local Palette = {
    background      = Color3.fromRGB(17, 17, 17),   -- #111111
    backgroundDeep  = Color3.fromRGB(12, 12, 13),   -- #0C0C0D
    surface         = Color3.fromRGB(23, 23, 24),   -- #171718
    surfaceRaised   = Color3.fromRGB(30, 30, 32),   -- #1E1E20
    surfaceHover    = Color3.fromRGB(38, 38, 41),   -- #262629
    border          = Color3.fromRGB(46, 46, 50),   -- #2E2E32
    borderSoft      = Color3.fromRGB(34, 34, 37),   -- #222225
    text            = Color3.fromRGB(246, 246, 247),
    textMuted       = Color3.fromRGB(154, 154, 162),
    textDim         = Color3.fromRGB(108, 108, 116),
    accent          = Color3.fromRGB(255, 32, 45),  -- #FF202D
    accentDark      = Color3.fromRGB(150, 14, 24),  -- #960E18
    success         = Color3.fromRGB(52, 211, 153),
    warning         = Color3.fromRGB(251, 191, 36),
}
```

Every component reads from this table. Change `background`, `surface*`, `border`
and the text greys to retheme the whole dashboard.

The **accent** is special: it is runtime state (`Settings.accent`) so users can
change it from the Settings page. To change the *factory* accent:

1. Update `Palette.accent` (used as `DEFAULT_SETTINGS.accent`).
2. Optionally update the accent gradient stop in `shade(color, …)` calls — they are
   derived automatically.
3. Add or replace swatches in `buildSettings`:

```lua
local swatches = {
    { Name = "Crimson", Color = Color3.fromRGB(255, 32, 45) },
    { Name = "Rose",    Color = Color3.fromRGB(255, 77, 109) },
    -- add your own; the row is laid out at 46 px per swatch
}
```

Selected swatches are detected by colour with a small tolerance, so hex values do
not need to match exactly.

---

## 2. Typography

Fonts are created once, defensively, in the `Faces` table:

```lua
local Faces = {
    title     = fontFace("Montserrat", Enum.FontWeight.ExtraBold),
    titleSoft = fontFace("Montserrat", Enum.FontWeight.Bold),
    body      = fontFace("GothamSSm",  Enum.FontWeight.Medium),
    bodyBold  = fontFace("GothamSSm",  Enum.FontWeight.Bold),
    mono      = fontFace("RobotoMono", Enum.FontWeight.Medium),
}
```

`fontFace` falls back to `Enum.Font.GothamBold` if a family cannot be created, so
the UI never breaks on a client that is missing a font file.

To change families, replace the strings:

```lua
title = fontFace("Oswald", Enum.FontWeight.Bold),
body  = fontFace("Inter",  Enum.FontWeight.Medium),
```

Text sizes are literal `TextSize` values on each label. The type scale is roughly:

| Role | Size |
|---|---|
| Page title | 24 |
| Hero title | 52 |
| Section heading | 18–24 |
| Card title | 13–18 |
| Body | 11–12.5 |
| Micro labels | 8–10 |

---

## 3. Rebranding

| What | Where |
|---|---|
| Header wordmark (`ARENA` / `HUB`) | `buildInterface` → `wordmark`, `wordmarkAccent` |
| Header tagline | `"P R E M I U M   I N T E R F A C E"` label under the wordmark |
| Home hero title | `buildHome` → `headline` (`"ARENA"`) |
| Home welcome title | `buildHome` → `"ARENA HUB"` label |
| Watermark | `buildInterface` → `"ARENA HUB"` label |
| Window title / credits hero | `buildCredits` → `"ARENA HUB"` |
| Version strings | `v4.1.0` appears in the header pill, status bar, credits, API table and the boot print |
| Loader URL | `buildMisc` → the `copyText("loadstring…")` call |
| File paths | `Storage.folder`, `Storage.file` |
| ScreenGui name | `create("ScreenGui", { Name = "ArenaHub", … })` |

If you change `ARENA` to a longer word, move the `HUB` label and give the wordmark
more width:

```lua
-- buildInterface
Size = UDim2.fromOffset(200, 22),          -- widened
-- and the accent label x offset:
Position = UDim2.new(0, 66 + 74, 0, 13),   -- adjust to fit
```

Rebrand the metadata too:

```lua
environment.ArenaHub = { Version = "4.1.0", ... }
print("[Arena Hub] v4.1.0 initialised …")
```

---

## 4. Social & community links

Home page buttons and the "Join Discord" action come from one table in section
**07 · APPLICATION SHELL**:

```lua
local SOCIAL_LINKS = {
    { Icon = "discord", Label = "Discord", Hint = "Community server", Url = "https://discord.gg/arenahub" },
    { Icon = "youtube", Label = "YouTube", Hint = "Video guides",     Url = "https://youtube.com/@arenahub" },
    { Icon = "tiktok",  Label = "TikTok",  Hint = "Short clips",      Url = "https://tiktok.com/@arenahub" },
}
```

### Credits & community links

In `buildCredits`:

```lua
local members = {
    { Name = "7z", Role = "FOUNDER · LEAD DEVELOPER", Desc = "…", Icon = "terminal", Link = "https://github.com/z-7z" },
    -- …
}

local links = {
    { Text = "GitHub",  Icon = "github",  Url = "…", X = 574 },
    { Text = "Discord", Icon = "discord", Url = "…", X = 690 },
    { Text = "YouTube", Icon = "youtube", Url = "…", X = 806 },
}
```

### Misc tiles

`buildMisc` contains the job-id, Discord, loader and notification tiles. Replace the
URL in the Discord tile and in the loader `copyText` call if you fork the project.

---

## 5. Home feature cards

In `buildHome`:

```lua
local cards = {
    { Title = "CONFIG",   Desc = "Configure your experience.", Icon = "config",   Page = "Config",   Meta = "PROFILES" },
    { Title = "MISC",     Desc = "Additional utilities.",      Icon = "misc",     Page = "Misc",     Meta = "TOOLS" },
    { Title = "SETTINGS", Desc = "Customize your interface.",  Icon = "settings", Page = "Settings", Meta = "APPEARANCE" },
}
```

`Page` must match a key in `Pages`. `Icon` must match a key in `Icons`. The row is
laid out at 296 px per card with 14 px gaps — keep three entries for the cleanest
look, or adjust `baseX`/`Size` if you add a fourth.

---

## 6. Adding a page

Example: a "Themes" page.

1. **Build it** — after `buildCredits`, add:

```lua
local function buildThemes()
    local page = newPage("Themes")

    Components.pageHeader(page, {
        Title = "Themes",
        Subtitle = "Curated colour combinations.",
        Badge = "EXPERIMENTAL",
        BadgeIcon = "palette",
        BadgeWidth = 132,
    })

    Components.iconChip(page, {
        Icon = "palette",
        Size = 52,
        Position = UDim2.fromOffset(0, 72),
    })
    textLabel(page, {
        Position = UDim2.fromOffset(0, 136),
        Size = UDim2.fromOffset(500, 20),
        Text = "Your new page is live.",
        TextSize = 13,
        FontFace = Faces.bodyBold,
    })

    return page
end
```

2. **Create it in `boot`** — next to the other builders:

```lua
buildHome()
buildConfig()
buildMisc()
buildSettings()
buildCredits()
buildThemes()   -- add this line
```

3. **Add a nav destination** — a fourth header tab needs a slot:

```lua
Nav.order = { "Home", "Pages", "Credits", "Themes" }
Nav.icons = { Home = "home", Pages = "pages", Credits = "credits", Themes = "palette" }
Nav.positions = { Home = 0, Pages = 104, Credits = 208, Themes = 312 }
```

The nav bar is `316` wide in `buildInterface`; widen it to `420` and shift the
indicator maths (`325 + offset + 50`) if needed. Alternatively add it to the
**Pages dropdown**:

```lua
local dropdownItems = {
    { Name = "Config",   Icon = "config",   Desc = "Presets & profiles" },
    { Name = "Misc",     Icon = "misc",     Desc = "Clipboard utilities" },
    { Name = "Settings", Icon = "settings", Desc = "Appearance & UI" },
    { Name = "Themes",   Icon = "palette",  Desc = "Colour presets" },   -- new
}
```

4. **If the page should light up the "Pages" tab** — in `Nav.show` and
   `currentNavKey`:

```lua
if name == "Config" or name == "Misc" or name == "Settings" or name == "Themes" then
    navKey = "Pages"
end
```

5. **Optional API listing** — add `"Themes"` to the `environment.ArenaHub.Pages`
   array and to the credits "5 PAGES" chip (now 6).

Page content coordinates are relative to the page origin (`0,0`) inside a
`916 × 496` area (window `960 × 620` minus header, status bar and padding). Use the
existing pages as templates.

---

## 7. Sizing & layout

- The window is `960 × 620` (`buildInterface`, `window.Size`). All child coordinates
  assume this canvas.
- The body area is `522` high and padded `18 / 22 / 8 / 22`, leaving a
  **916 × 496** content grid.
- Pages position absolutely; there is no layout automation, which keeps spacing
  predictable. Multiples of 2 look best (`14 / 16 / 18 / 22 / 44`).
- If you resize the window, update:

| Element | Current geometry |
|---|---|
| Window | `960 × 620`, radius 18 |
| Header | `66` tall; nav at `x = 322`, buttons `100 × 30` |
| Body | `y = 66`, height `522` |
| Status bar | `x = 14, y = 588`, `932 × 24` |
| Home hero | `416` + `16` gap + `484`, height `272` |
| Feature cards | `296 × 152` at `0 / 310 / 620`, `y = 288` |
| Config cards | `476 × 432` and `424` wide column at `x = 492` |
| Settings cards | `451 × 432` at `x = 0` and `465` |
| Credits cards | `296 × 168` at `0 / 310 / 620` |

- **Automatic scaling** is handled by `computeScale()`:

```lua
local factor = math.min(viewport.X / 1040, viewport.Y / 760)
local scale = math.clamp(factor, 0.6, 1.15) * Settings.uiScale
local ceiling = math.min(viewport.X / 1010, viewport.Y / 670)
return math.clamp(scale, 0.45, math.max(ceiling, 0.45))
```

Tune the divisors to make the dashboard larger or smaller by default.

---

### Mobile shell

The touch layout does not use the `960 × 620` canvas. Its sizes come from
`computeMobileMetrics()` in section `09 · Mobile layout`:

```lua
local basis = math.min(viewport.X, viewport.Y)
M.touch = math.clamp(basis * 0.085, 42, 84)   -- tap target unit
M.body  = math.clamp(basis / 46, 12, 26)      -- base text size
M.nav   = math.clamp(basis * 0.118, 56, 112)  -- bottom bar height
M.scale = math.clamp(basis / 780, 1, 1.6)     -- switch / slider component scale
```

| Intent | Change |
|---|---|
| Bigger tap targets | Raise the `touch` floor (e.g. `48`) |
| Denser pages | Lower the `gap` divisor or the `small` floor |
| Taller tab bar | Raise the `nav` divisor (`0.118 → 0.14`) |
| Wider tablet column | Change `720` in `mobilePage` (`contentWidth`) |
| Always use the desktop window | Set `local IS_TOUCH_DEVICE = false` |
| Always use the mobile shell | Set `local IS_TOUCH_DEVICE = true` |

Card heights in the mobile pages are computed with the same expressions used to
place their children. If you add a row, add its height to the card's `cardHeight`
expression as well, otherwise the card clips it.

Mobile-specific components that accept tuning props:

| Component | Extra props |
|---|---|
| `Components.card` | `Size`, `LayoutOrder`, `Shadow` |
| `Components.button` | `Size`, `LayoutOrder`, `TextSize`, `IconSize` |
| `Components.toggle` | `Scale`, `TextSize`, `DescSize` |
| `Components.slider` | `Scale`, `TrackOffset`, `Height`, `TextSize` |
| `Components.field` | `TextSize`, `IconSize` |
| `Components.kbd` | `Width`, `Height`, `TextSize` |

---

## 8. Motion

All tweens go through one helper:

```lua
local function tween(instance, props, duration, style, direction)
    ...
end
```

It shortens every duration to `0.01` when `Settings.animations == false`, which is
why the Settings toggle affects the entire UI.

- Page transitions: `Nav.show` (0.16 s out, 0.28 s in, 18 px slide).
- Hover states: 0.15–0.22 s, `Quint`/`Quad` easing.
- Hero controller float: 2.1 s sine loop.
- Ring pulse: 2.4 s sine loop.
- Ripple: centred circle expanding to `width × 1.6` in 0.45 s.

Disable a specific loop by removing its `task.spawn` block, or gate it on
`Settings.animations` (the existing loops already do).

---

## 9. Shadows

`addShadow(frame, options)` creates a sibling black frame behind the target,
registered in the `Shadows` list so the Settings toggle can hide all of them at
once. Options: `radius`, `offset`, `offsetX`, `transparency`.

---

## 10. Swapping the icon set

Icons live in one table (section 02):

```lua
local Icons = {
    home = { url = iconify("lucide:house") },
    ...
}
```

`iconify(name, color)` builds `https://api.iconify.design/<name>.svg?color=<color>&height=64`.
Any Iconify icon works: `lucide:*`, `simple-icons:*`, `ph:*`, `tabler:*`, and so on.

```lua
config = { url = iconify("tabler:adjustments-horizontal") },
misc   = { url = iconify("ph:toolbox-duotone") },
```

Two rules:

1. The URL must return an image the executor can rasterise (SVG works when
   `getcustomasset` supports it; PNG is the safest fallback).
2. The artwork should be white/monochrome, because the UI tints it with
   `ImageColor3`. Adding `?color=%23ffffff` (the default) keeps that working.

Optional per-icon fallback for executors without HTTP:

```lua
settings = { url = iconify("lucide:settings"), fallback = "rbxassetid://YOUR_ASSET_ID" },
```

`bindIcon` uses `fallback` until the CDN version is cached.

---

## 11. Using the bundled hero artwork in-game

`assets/hero-gamepad.png` is the promotional illustration used in this repository.
To show it inside the hero panel instead of the vector controller:

1. Upload the PNG to Roblox (Creator Dashboard → Development Items → Images) or any
   decal uploader, and copy the asset id.
2. In `buildHome`, replace the `pad` construction with:

```lua
local pad = create("ImageLabel", {
    Name = "GamepadArt",
    Position = UDim2.fromOffset(268, 56),
    Size = UDim2.fromOffset(196, 196),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Image = "rbxassetid://YOUR_ASSET_ID",
    ImageColor3 = Color3.new(1, 1, 1),
    ScaleType = Enum.ScaleType.Fit,
    ZIndex = 6,
    Parent = hero,
})
```

The float animation reads `pad.Parent`/`Settings.animations` and `pad.Position`, so
keep the variable name `pad` and the base position in `padBase` if you want the
motion to keep working.

To instead stream the PNG from a URL, reuse the icon pipeline:

```lua
local pad = Components.icon(hero, {
    Name = "GamepadArt",
    Icon = "gamepad",              -- keep the key
    Size = UDim2.fromOffset(196, 196),
    Position = UDim2.fromOffset(285, 50),
    Color = Color3.new(1, 1, 1),   -- no tint
    ZIndex = 6,
})
```

…and change `Icons.gamepad.url` to your PNG URL. Note that the pipeline tints with
`ImageColor3`; white keeps the artwork unchanged.

---

## 12. Behaviour hooks

- **`Settings`** — one table holds every preference; persist it with `persist()`.
- **`Controls`** — registry of toggle/slider controls; `App.syncSettings()` pushes
  `Settings` values into them with `silent = true`.
- **`onAccent(fn)` / `applyAccent(color)`** — register a callback that repaints an
  element when the accent changes. Every accent element in the UI uses it.
- **`Components.notify{...}`** — any custom action can post a toast.
- **`copyText(value, label)`** — clipboard with graceful fallback and toast.

Example custom action:

```lua
Components.button(someCard, {
    Text = "Copy profile name",
    Icon = "clipboard",
    Width = 180,
    Height = 34,
    Position = UDim2.fromOffset(18, 100),
    OnClick = function()
        copyText(Settings.profile, "Profile name")
    end,
})
```
