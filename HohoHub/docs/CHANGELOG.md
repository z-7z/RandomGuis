# Changelog

All notable changes to Arena Hub are documented here.
Format based on [Keep a Changelog](https://keepachangelog.com/), versioning follows
`MAJOR.MINOR.PATCH` of the interface.

---

## [4.1.0] — 2026-12-06

### Added

- **Mobile / touch shell** — `IS_TOUCH_DEVICE` detection at boot. Phones and tablets
  get a dedicated full-screen layout instead of the floating desktop window:
  compact header (logo, wordmark, status pill, close), a five-tab bar pinned to the
  bottom edge, and a scrolling frame for each of the five pages.
- **Adaptive metrics** — `computeMobileMetrics()` derives padding, gaps, type scale,
  tap targets, bar height and card heights from the smaller viewport axis, with
  clamps for `360 × 640` phones through `1024 × 768` tablets.
- **Centred content column** — mobile pages cap at `720 px` and centre themselves on
  wide screens; the tab bar uses the same cap.
- **Re-tap to scroll** — tapping the already-active bottom tab animates the page back
  to the top.
- **Component tuning props** — `Size` / `LayoutOrder` on cards and buttons,
  `Scale` / `TextSize` / `DescSize` on toggles, `Scale` / `TrackOffset` / `Height` /
  `TextSize` on sliders, `TextSize` / `IconSize` on fields, `Height` / `TextSize` on
  keyboard chips.
- **Docs** — desktop-vs-touch installation notes, a touch usage section, mobile
  architecture chapter, metric tuning table and a mobile troubleshooting section.

### Changed

- Version bumped to `4.1.0` in the header pill, credits, API table and boot print.
- Boot print now reports the active layout:
  `[Arena Hub] v4.1.0 initialised · 5 pages · desktop layout · UI-only build`
  (or `mobile layout`).
- Welcome toast copy adapts to the active shell.

### Fixed

- Toast notifications clamp to the window width and honour `App.toastInset`, so they
  no longer overflow narrow windows or sit under the mobile tab bar.
- Confirmation dialogs clamp to phone widths and split their buttons from the same
  measured width.
- Desktop layout, geometry and interactions are unchanged.

---

## [4.0.0] — 2026-12-06

### Added

- **Complete standalone LuaU dashboard** — no UI libraries, no build step, no game
  hooks.
- **Window shell** — 960 × 620 canvas, crimson hairline border, gradient canvas,
  layered shadows, drop-in/out visual language.
- **Header** — custom `ARENA HUB` wordmark, segmented Home / Pages / Credits
  navigation with sliding accent indicator, version pill, minimise and close
  controls with confirmation.
- **Home page** — welcome block, social shortcuts (Discord / YouTube / TikTok),
  "Explore Config" and "Join Discord" actions, promotional hero panel with `2026`
  tag, `ARENA` wordmark, `UPDATE V4.0`, `X10 FASTER`, `#1 FREE HUB` pill, animated
  controller artwork, micro-stats, three interactive feature cards and a tip strip.
- **Config page** — profile list with empty state, load/delete per row, profile
  name field, auto-save and restore-on-launch toggles, storage panel with copy path
  and clear-all confirmation.
- **Misc page** — copy Job ID, copy Discord invite, copy one-line loader, test
  notification, keybind reference card.
- **Settings page** — six accent presets, live UI scale slider, animations and
  shadows toggles, status bar / FPS / watermark / notifications switches, system
  info, reset appearance, reset everything, close interface.
- **Credits page** — brand hero, three team cards with clipboard links, community
  bar with GitHub / Discord / YouTube and UI-only notice.
- **Persistence** — `HohoHub/settings.json` with validated settings and named
  profiles, optional depending on executor file API.
- **Icon pipeline** — 41 Iconify CDN icons, disk cache in `HohoHub/cache/`,
  progressive swap-in, runtime tinting, graceful failure.
- **Interaction layer** — draggable window with viewport clamping, animated page
  transitions, hover states, click ripples, toast notifications (max 3), modal
  confirmations, minimised state, `RightShift` visibility toggle.
- **Responsive scaling** — automatic `UIScale` based on viewport size combined with
  the user's UI scale, re-applied on viewport or camera changes.
- **Public API** — `getgenv().ArenaHub` with `Show`, `Toggle`, `Notify`, `Close`,
  `Version`, `Pages`.
- **Documentation** — README, installation, usage, customization, architecture,
  assets, troubleshooting and an Arabic guide.

### Verification

- Parsed with a Lua 5.1 grammar validator.
- Executed against a mocked Roblox API to exercise construction, navigation,
  controls, persistence, clipboard actions, minimise/restore and close flows.
- Layout audit on all five pages at the 960 × 620 design canvas.

### Known limitations

- UI only: no game interaction, no exploit functionality, no remote requests other
  than the optional icon downloads.
- Icons require `getcustomasset` and HTTP in the executor; otherwise artwork is
  absent but the interface remains fully usable.
- Profile persistence requires `readfile`/`writefile`; otherwise settings are
  session-only.
- SVG rasterisation depends on the executor; PNG fallbacks can be supplied per icon.
