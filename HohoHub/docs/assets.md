# Palette, fonts & icon URLs

Everything visual in Arena Hub comes from three places:

1. `Palette` + `Settings.accent` for colour.
2. `Faces` for typography.
3. The `Icons` table for artwork (public Iconify CDN URLs, tinted at runtime).

The bundled `assets/hero-gamepad.png` is documentation/launch artwork and is not
loaded by the script.

---

## 1. Colour tokens

| Token | Hex | Usage |
|---|---|---|
| `background` | `#111111` | Window canvas |
| `backgroundDeep` | `#0C0C0D` | Gradient bottom, status bar, fields |
| `surface` | `#171718` | Cards, nav shell, hero base |
| `surfaceRaised` | `#1E1E20` | Buttons, toggles, inner rows |
| `surfaceHover` | `#262629` | Hover backgrounds |
| `border` | `#2E2E32` | Card and control borders |
| `borderSoft` | `#222225` | Dividers |
| `text` | `#F6F6F7` | Primary text |
| `textMuted` | `#9A9AA2` | Secondary text |
| `textDim` | `#6C6C74` | Micro labels, hints |
| `accent` | `#FF202D` | Brand crimson (default) |
| `accentDark` | `#960E18` | Gradient stop for solid buttons |
| `success` | `#34D399` | Connection dot, success toasts |
| `warning` | `#FBBF24` | Warning toasts, storage notice |

### Accent presets exposed in Settings

| Name | Hex | Swatch order |
|---|---|---|
| Crimson (default) | `#FF202D` | 1 |
| Rose | `#FF4D6D` | 2 |
| Violet | `#A855F7` | 3 |
| Ocean | `#38BDF8` | 4 |
| Emerald | `#34D399` | 5 |
| Amber | `#FBBF24` | 6 |

Changing the accent repaints: window border, top accent line, logo tile, wordmark
`HUB`, welcome title, hero gradients, feature-card borders, icon chips, nav
indicator and active tab, slider fill, switch tracks, solid buttons, watermark,
selected swatch ring and every accent-tinted icon.

---

## 2. Typography

| Face | Family file | Weights used | Where |
|---|---|---|---|
| Display | `rbxasset://fonts/families/Montserrat.json` | ExtraBold, Bold | Wordmark, page titles, hero title, card titles, credits names |
| Body | `rbxasset://fonts/families/GothamSSm.json` | Medium, Bold | Descriptions, labels, navigation, toggles |
| Mono | `rbxasset://fonts/families/RobotoMono.json` | Medium | Version pill, FPS/ping, file paths, key caps, counts |

Fallbacks: if a family cannot be constructed, the label quietly falls back to
`Enum.Font.GothamBold` / `Enum.Font.Code` (mono).

---

## 3. Icon URLs

All icons are requested white and tinted with `ImageColor3` (except `logo`, which
requests crimson to stay readable before tinting). URL pattern:

```
https://api.iconify.design/<set>:<name>.svg?color=%23<rrggbb>&height=64
```

| Key | Iconify identifier | Requested colour | Used in | URL |
|---|---|---|---|---|
| `logo` | `lucide:flame` | `#FF202D` | Logo tile, Credits hero | `https://api.iconify.design/lucide:flame.svg?color=%23FF202D&height=64` |
| `home` | `lucide:house` | `#ffffff` | Home tab | `https://api.iconify.design/lucide:house.svg?color=%23ffffff&height=64` |
| `pages` | `lucide:layout-grid` | `#ffffff` | Pages tab | `https://api.iconify.design/lucide:layout-grid.svg?color=%23ffffff&height=64` |
| `credits` | `lucide:users-round` | `#ffffff` | Credits tab, badge | `https://api.iconify.design/lucide:users-round.svg?color=%23ffffff&height=64` |
| `config` | `lucide:sliders-horizontal` | `#ffffff` | Feature card, Config icon, dropdown, Home CTA | `https://api.iconify.design/lucide:sliders-horizontal.svg?color=%23ffffff&height=64` |
| `misc` | `lucide:box` | `#ffffff` | Feature card, Misc badge, dropdown | `https://api.iconify.design/lucide:box.svg?color=%23ffffff&height=64` |
| `settings` | `lucide:settings` | `#ffffff` | Feature card, dropdown | `https://api.iconify.design/lucide:settings.svg?color=%23ffffff&height=64` |
| `close` | `lucide:x` | `#ffffff` | Window controls, danger buttons | `https://api.iconify.design/lucide:x.svg?color=%23ffffff&height=64` |
| `minimize` | `lucide:minus` | `#ffffff` | Minimise button | `https://api.iconify.design/lucide:minus.svg?color=%23ffffff&height=64` |
| `restore` | `lucide:square` | `#ffffff` | Restore button | `https://api.iconify.design/lucide:square.svg?color=%23ffffff&height=64` |
| `arrowRight` | `lucide:arrow-right` | `#ffffff` | Card arrows, profile load | `https://api.iconify.design/lucide:arrow-right.svg?color=%23ffffff&height=64` |
| `chevronDown` | `lucide:chevron-down` | `#ffffff` | Reserved for custom menus | `https://api.iconify.design/lucide:chevron-down.svg?color=%23ffffff&height=64` |
| `check` | `lucide:check` | `#ffffff` | Selected swatch, saved profile, success | `https://api.iconify.design/lucide:check.svg?color=%23ffffff&height=64` |
| `discord` | `simple-icons:discord` | `#ffffff` | Social row, Misc tile, credits | `https://api.iconify.design/simple-icons:discord.svg?color=%23ffffff&height=64` |
| `youtube` | `simple-icons:youtube` | `#ffffff` | Social row, credits | `https://api.iconify.design/simple-icons:youtube.svg?color=%23ffffff&height=64` |
| `tiktok` | `simple-icons:tiktok` | `#ffffff` | Social row | `https://api.iconify.design/simple-icons:tiktok.svg?color=%23ffffff&height=64` |
| `github` | `simple-icons:github` | `#ffffff` | Credits links | `https://api.iconify.design/simple-icons:github.svg?color=%23ffffff&height=64` |
| `save` | `lucide:save` | `#ffffff` | Save actions, profile rows | `https://api.iconify.design/lucide:save.svg?color=%23ffffff&height=64` |
| `folder` | `lucide:folder-open` | `#ffffff` | Storage, empty state, field icon | `https://api.iconify.design/lucide:folder-open.svg?color=%23ffffff&height=64` |
| `trash` | `lucide:trash-2` | `#ffffff` | Delete actions | `https://api.iconify.design/lucide:trash-2.svg?color=%23ffffff&height=64` |
| `refresh` | `lucide:rotate-ccw` | `#ffffff` | Resets, clear actions | `https://api.iconify.design/lucide:rotate-ccw.svg?color=%23ffffff&height=64` |
| `shield` | `lucide:shield-check` | `#ffffff` | Tip strip | `https://api.iconify.design/lucide:shield-check.svg?color=%23ffffff&height=64` |
| `zap` | `lucide:zap` | `#ffffff` | Reserved | `https://api.iconify.design/lucide:zap.svg?color=%23ffffff&height=64` |
| `cpu` | `lucide:cpu` | `#ffffff` | Reserved | `https://api.iconify.design/lucide:cpu.svg?color=%23ffffff&height=64` |
| `monitor` | `lucide:monitor` | `#ffffff` | Reserved | `https://api.iconify.design/lucide:monitor.svg?color=%23ffffff&height=64` |
| `palette` | `lucide:palette` | `#ffffff` | Settings badge, credits member | `https://api.iconify.design/lucide:palette.svg?color=%23ffffff&height=64` |
| `bell` | `lucide:bell` | `#ffffff` | Notification tile | `https://api.iconify.design/lucide:bell.svg?color=%23ffffff&height=64` |
| `clipboard` | `lucide:clipboard-copy` | `#ffffff` | Copy tiles | `https://api.iconify.design/lucide:clipboard-copy.svg?color=%23ffffff&height=64` |
| `link` | `lucide:link-2` | `#ffffff` | Member links | `https://api.iconify.design/lucide:link-2.svg?color=%23ffffff&height=64` |
| `terminal` | `lucide:terminal` | `#ffffff` | Loader, credits | `https://api.iconify.design/lucide:terminal.svg?color=%23ffffff&height=64` |
| `keyboard` | `lucide:keyboard` | `#ffffff` | Keybind tip | `https://api.iconify.design/lucide:keyboard.svg?color=%23ffffff&height=64` |
| `info` | `lucide:info` | `#ffffff` | Toast / modal icon | `https://api.iconify.design/lucide:info.svg?color=%23ffffff&height=64` |
| `user` | `lucide:user-round` | `#ffffff` | Reserved avatar | `https://api.iconify.design/lucide:user-round.svg?color=%23ffffff&height=64` |
| `globe` | `lucide:globe` | `#ffffff` | Member links | `https://api.iconify.design/lucide:globe.svg?color=%23ffffff&height=64` |
| `sparkles` | `lucide:sparkles` | `#ffffff` | Version pill, welcome pill | `https://api.iconify.design/lucide:sparkles.svg?color=%23ffffff&height=64` |
| `gamepad` | `lucide:gamepad-2` | `#ffffff` | Home hero artwork | `https://api.iconify.design/lucide:gamepad-2.svg?color=%23ffffff&height=64` |
| `layers` | `lucide:layers` | `#ffffff` | Reserved | `https://api.iconify.design/lucide:layers.svg?color=%23ffffff&height=64` |
| `gauge` | `lucide:gauge` | `#ffffff` | Reserved | `https://api.iconify.design/lucide:gauge.svg?color=%23ffffff&height=64` |
| `activity` | `lucide:activity` | `#ffffff` | Reserved | `https://api.iconify.design/lucide:activity.svg?color=%23ffffff&height=64` |
| `lock` | `lucide:lock-keyhole` | `#ffffff` | Reserved | `https://api.iconify.design/lucide:lock-keyhole.svg?color=%23ffffff&height=64` |
| `rows` | `lucide:rows-3` | `#ffffff` | Drag tip | `https://api.iconify.design/lucide:rows-3.svg?color=%23ffffff&height=64` |
> `chevronDown`, `zap`, `cpu`, `monitor`, `layers`, `gauge`, `activity`, `lock`,
> `user` and `check` are part of the shared set for extensions; some are used on
> every page and some only in specific states (selection, toasts, future pages).

### How the URLs are built

```lua
local function iconify(name, color)
    return "https://api.iconify.design/" .. name .. ".svg?color="
        .. (color or "%23ffffff") .. "&height=64"
end

local Icons = {
    settings = { url = iconify("lucide:settings") },              -- white
    logo      = { url = iconify("lucide:flame", "%23FF202D") },  -- crimson
}
```

`#` must be URL-encoded as `%23` inside the query string.

---

## 4. Icon lifecycle

1. `Components.icon` creates an `ImageLabel` and calls `bindIcon(label, key)`.
2. `bindIcon` sets `Image` to the disk-cached string, an optional `fallback`, or `""`.
3. The key is registered in `IconWatchers`.
4. `upgradeIcons()` runs once in the background:
   - for each watched key, `downloadIcon` checks `Settings.remoteIcons` and the
     executor capabilities;
   - ensures `HohoHub/cache/`;
   - downloads the SVG once (`HohoHub/cache/icon_<key>.svg`);
   - resolves it with `getcustomasset`;
   - stores the result in `IconCache` and swaps it into every label using that key.

Because the SVG is monochrome and the label is tinted, one download serves every
accent colour. Cache files are reused on the next launch — the network is only
touched once per icon.

### Fallback strategy

| Situation | Result |
|---|---|
| Normal executor | Icon loads after ~0.3 s, tinted |
| Cached from a previous run | Icon appears instantly |
| No HTTP / no `getcustomasset` | `Image` stays at `fallback` or blank; layout unchanged |
| `remoteIcons = false` | No downloads are attempted |
| Custom Iconify name | Works as long as the set is public and the URL returns SVG |

You can add a Roblox fallback per icon:

```lua
settings = {
    url = iconify("lucide:settings"),
    fallback = "rbxassetid://1234567890",
},
```

`bindIcon` uses `fallback` until (or unless) the CDN version resolves.

---

## 5. Bundled artwork

| File | Size | Purpose |
|---|---|---|
| `assets/hero-gamepad.png` | 1408 × 768, ~1.4 MB | Promotional illustration for the README, launch posts and previews. The in-game hero uses the vector `gamepad` icon instead, so the script has no hard dependency on an uploaded asset. |

`docs/customization.md` explains how to upload the PNG and display it inside the hero
panel with an `rbxassetid://` image or via the icon pipeline.

---

## 6. Licensing

| Source | License |
|---|---|
| [Lucide](https://lucide.dev) icons (via Iconify) | ISC |
| [Simple Icons](https://simpleicons.org) brand marks | CC0 1.0 (brand marks belong to their owners) |
| [Iconify](https://iconify.design) API | Free public API; be considerate with request volume — Arena Hub caches to disk to minimise calls |
| Bundled hero illustration | Original AI-generated asset for this repository |

Roblox is a trademark of Roblox Corporation. This project is not affiliated with
Roblox or with any executor vendor.
