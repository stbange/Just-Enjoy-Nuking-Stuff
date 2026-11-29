# Accessibility, Comfort, and Localization Specification

## Purpose
Defines subtitles and SFX captions, colorblind-safe non-color-only indicators, UI scaling, photosensitivity and reduced-motion toggles, motor/difficulty assists, ARIA-accessible menus, and complete externalized `en`/`de` localization with overflow safety.

## Requirements

### Requirement: Subtitles, Colorblind Safety, UI Scaling, and Photosensitivity Comfort
The game SHALL provide speaker-tagged subtitles and critical SFX captions with configurable size and high-contrast backdrop, colorblind-safe HUD presets (`Deuteranopia`, `Protanopia`, `Tritanopia`) pairing numeric percentages and icons so status never relies on color alone, UI scaling (`85%`–`140%`), and a Reduced Motion / Photosensitivity toggle disabling gait bob, screen shake, Horror Moon light flicker, and Mini-Nuke flash.

#### Scenario: Reduced Motion and Colorblind Mode adapt combat HUD and visuals
- **WHEN** the player enables Reduced Motion and Deuteranopia mode before planetary combat
- **THEN** cockpit gait bob, screen shake, and strobe/nuke flashes are suppressed and paper-doll/heat indicators show colorblind-safe colors plus explicit numeric percentages and `XX` markers

### Requirement: Motor Assists, Left-Handed Mobile Deck, Difficulty Assists, and ARIA Menus
The game SHALL support hold-vs-toggle options for Fire and Override, a Left-Handed Mobile Deck mirror layout swapping throttle/walk and fire/look sides, optional difficulty assists (relaxed heat and reduced incoming damage), and keyboard-navigable ARIA-labeled Web menus (`role="dialog"`, `aria-live` subtitles, visible focus outlines).

#### Scenario: Enabling Left-Handed Mobile Deck mirrors controls cleanly without overlap
- **WHEN** a mobile player enables Left-Handed Deck in Settings
- **THEN** movement/throttle controls move to the right side and fire/look/aim controls move to the left side with zero overlap

### Requirement: Complete Externalized Localization, Expansion Safety, and Locale Formatting
All player-facing text in Lua and Web HTML SHALL load from unbaked `game/locales/<lang>.json` files (`en` and `de` shipped, automatic fallback to `en` on missing keys), SHALL render UTF-8 diacritics without button clipping or overlap up to `+35%` expansion on `390px` portrait screens, and SHALL format C-Bills and numbers per active locale (`25,000` vs `25.000`).

#### Scenario: Switching to German updates Lua and Web UI cleanly with zero portrait overflow
- **WHEN** a player switches language to German (`de`) on a `390x844` mobile portrait viewport
- **THEN** all menus, briefings, cockpit warnings, and Pocket Deck labels display German strings with German number separators and zero clipped or overlapping controls
