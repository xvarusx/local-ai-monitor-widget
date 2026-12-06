# Theme Token Reference

## Source
All tokens come from Omarchy's **Color** and **Style** singletons (`qs.Commons`).  
**Never hardcode colors, radii, spacing, or fonts.**  
Use the singleton properties directly in QML bindings.

---

## Color Tokens (`Commons.Color`)

### Foundational Palette
| Token | Type | Source | Fallback |
|-------|------|--------|----------|
| `Color.foreground` | color | `colors.toml` `foreground` | `#cacccc` |
| `Color.background` | color | `colors.toml` `background` | `#101315` |
| `Color.accent` | color | `colors.toml` `accent` | `#cacccc` |
| `Color.urgent` | color | `colors.toml` `red`/`color1` | `#a55555` |
| `Color.muted` | color | `colors.toml` `muted` | `#707880` |

### Surface Roles (Bar)
| Token | Type | Fallback |
|-------|------|----------|
| `Color.bar.background` | color | `Color.background` |
| `Color.bar.text` | color | `Color.foreground` |
| `Color.bar.active` | color | `Color.urgent` |

### Surface Roles (Popups / Cards / Panels)
| Token | Type | Fallback |
|-------|------|----------|
| `Color.popups.background` | color | `Color.background` |
| `Color.popups.text` | color | `Color.foreground` |
| `Color.popups.border` | color | `Color.accent` |

### Surface Roles (Tooltip)
| Token | Type | Fallback |
|-------|------|----------|
| `Color.tooltip.background` | color | `Color.background` |
| `Color.tooltip.text` | color | `Color.foreground` |
| `Color.tooltip.border` | color | `Color.foreground` |

### Surface Roles (Notifications)
| Token | Type | Fallback |
|-------|------|----------|
| `Color.notifications.background` | color | `Color.background` |
| `Color.notifications.text` | color | `Color.foreground` |
| `Color.notifications.border` | color | `Color.accent` |
| `Color.notifications.countdown` | color | `Color.accent` |

### Surface Roles (Menu)
| Token | Type | Fallback |
|-------|------|----------|
| `Color.menu.background` | color | `Color.background` |
| `Color.menu.text` | color | `Color.foreground` |
| `Color.menu.border` | color | `Color.foreground` |
| `Color.menu.scrim` | color | `Util.alpha(Color.background, 0.5)` |
| `Color.menu.selectedBackground` | color | `Util.alpha(Color.foreground, 0.08)` |
| `Color.menu.selectedText` | color | `Color.accent` |
| `Color.menu.selectedBorder` | color | `Util.alpha(Color.foreground, 0.0)` |

### Surface Roles (Polkit / Lock)
| Token | Type | Fallback |
|-------|------|----------|
| `Color.polkit.background` | color | `Color.background` |
| `Color.polkit.text` | color | `Color.foreground` |
| `Color.polkit.textError` | color | `Color.urgent` |
| `Color.polkit.border` | color | `Color.accent` |
| `Color.polkit.borderError` | color | `Color.urgent` |
| `Color.polkit.accent` | color | `Color.accent` |
| `Color.lock.background` | color | `Util.alpha(Color.background, 0.8)` |
| `Color.lock.text` | color | `Color.foreground` |
| `Color.lock.border` | color | `Color.foreground` |
| `Color.lock.borderActive` | color | `Color.accent` |
| `Color.lock.borderError` | color | `Color.urgent` |

---

## Style Tokens (`Commons.Style`)

### Corner Radius & Gaps
| Token | Type | Source |
|-------|------|--------|
| `Style.cornerRadius` | int | Hyprland `decoration:rounding` (auto-refreshed) |
| `Style.gapsOut` | int | Half of Hyprland `general:gaps_out` |

### Spacing Scale
All spacing derives from `Style.spacing.<token>` (scaled by `effectiveSpacingScale`):

| Token | Default (px) | Use Case |
|-------|--------------|----------|
| `Style.spacing.hairline` | 1 | Dividers, focus rings |
| `Style.spacing.xxs` | 2 | Tight inline gaps |
| `Style.spacing.xs` | 3 | Icon-text gaps |
| `Style.spacing.sm` | 4 | Small padding |
| `Style.spacing.md` | 6 | Standard padding |
| `Style.spacing.lg` | 8 | Control gaps, row gaps |
| `Style.spacing.xl` | 10 | Section gaps |
| `Style.spacing.xxl` | 12 | Panel padding |
| `Style.spacing.xxxl` | 14 | Large gaps |
| `Style.spacing.huge` | 18 | Hero spacing |

**Control-specific:**
| Token | Default (px) |
|-------|--------------|
| `Style.spacing.controlGap` | 8 |
| `Style.spacing.controlPaddingX` | 10 |
| `Style.spacing.controlPaddingY` | 6 |
| `Style.spacing.controlHeight` | 28 |
| `Style.spacing.inputPaddingY` | 7 |

**Panel-specific:**
| Token | Default (px) |
|-------|--------------|
| `Style.spacing.panelGap` | 14 |
| `Style.spacing.panelPadding` | 18 |
| `Style.spacing.popupPadding` | 14 |

### Typography
| Token | Default (px) | Use Case |
|-------|--------------|----------|
| `Style.font.family` | `"monospace"` | All text (follows fontconfig alias) |
| `Style.font.resolvedFamily` | concrete | For display/debug only |
| `Style.font.baseSize` | 12 | Root rem size |
| `Style.font.caption` | 10 | Small labels |
| `Style.font.bodySmall` | 11 | Secondary text |
| `Style.font.body` | 12 | Primary text |
| `Style.font.subtitle` | 13 | Sub-headings |
| `Style.font.title` | 14 | Titles |
| `Style.font.heading` | 16 | Headings |
| `Style.font.display` | 24 | Large display |
| `Style.font.displayLarge` | 28 | Hero text |
| `Style.font.iconSmall` | =bodySmall | Small icons |
| `Style.font.icon` | =title | Standard icons |
| `Style.font.iconLarge` | 18 | Large icons |

**Bar-specific:**
| Token | Default (px) |
|-------|--------------|
| `Style.bar.sizeHorizontal` | 26 |
| `Style.bar.sizeVertical` | 28 |
| `Style.bar.iconSlot` | 27 |
| `Style.bar.iconCanvas` | 16 |
| `Style.bar.iconFont` | 13 |
| `Style.bar.iconSize` | 12 |
| `Style.bar.statusSlot` | 21 |

### State Colors (Resolved)
Use these for interactive surfaces (buttons, rows, cards):

| Token | Description |
|-------|-------------|
| `Style.normalFill` | Idle background |
| `Style.hoverFill` | Hover/keyboard cursor background |
| `Style.selectedFill` | Selected/active background |
| `Style.pressedFill` | Momentary press background |
| `Style.focusFillColor` | Focus ring background |
| `Style.normalBorderColor` | Idle border |
| `Style.hoverBorderColor` | Hover border |
| `Style.selectedBorderColor` | Selected border |
| `Style.focusBorderColor` | Focus border |

**Helper functions (preferred for controls):**
```qml
// Rectangle background for any focusable/hoverable control
Rectangle {
  color: Style.controlFill(focused, hot, foreground, accent)
  border.color: Style.controlBorder(focused, hot, foreground, accent)
  border.width: Style.controlBorderWidth(focused, hot)
}
```

### Animations
| Token | Description |
|-------|-------------|
| `Style.duration(ms)` | Returns `ms` normally, `0` when `reduceMotion` true |
| `Style.easeOut` | `[0.23, 1.0, 0.32, 1.0, 1.0, 1.0]` Bezier for entrances |

**Usage:**
```qml
Behavior on opacity {
  NumberAnimation {
    duration: Style.duration(180)
    easing.type: Easing.Bezier
    easing.bezierCurve: Style.easeOut
  }
}
```

---

## FALLBACK Palette (Constitution Principle I)

**Only used when Color singleton unavailable (should never happen in Omarchy 4).**

```qml
// FALLBACK.qml - clearly marked, logs warning on use
pragma Singleton
QtObject {
  readonly property color foreground: "#cacccc"
  readonly property color background: "#101315"
  readonly property color accent: "#7aa2f7"
  readonly property color urgent: "#f7768e"
  readonly property color muted: "#414868"
  readonly property int cornerRadius: 8

  // Minimal surface roles
  readonly property color cardBackground: background
  readonly property color cardText: foreground
  readonly property color cardBorder: accent
}
```

**Usage guard:**
```qml
import qs.Commons as Commons

Item {
  property color bg: Commons.Color ? Commons.Color.background : FALLBACK.background
  Component.onCompleted: {
    if (!Commons.Color) console.warn("aicard: FALLBACK palette active — Omarchy theme not available")
  }
}
```

---

## Constitution Compliance

| Principle | How Satisfied |
|-----------|---------------|
| I. Theme Fidelity | All tokens from Color/Style singletons; FALLBACK only with warning |
| VII. Performance Budget | Bindings are reactive; no polling for theme changes |
| IX. Small Units | Token reference is documentation; UI files use direct bindings |