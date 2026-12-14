# 🗂️ Ubuntu Workspaces (`mush.workspaces`)

A dynamic Ubuntu & GNOME-inspired pill-and-dots workspace indicator for the [Omarchy](https://omarchy.org/) status bar ([Quickshell](https://quickshell.outfoxxed.me/) / Hyprland).

![Ubuntu Workspaces Preview](preview.png)

---

## ✨ Features

- **💫 Ubuntu / GNOME Aesthetic**: The active workspace expands into a sleek rounded pill indicator, while inactive workspaces sit cleanly as minimal circular dots.
- **🖥️ Per-Monitor Workspace Blocks**: Follows Omarchy's per-monitor workspace blocks (`1–10`, `11–20`, etc.) and guest workspaces, keeping each monitor's bar synced to its own active workspace.
- **⚡ Dynamic & Hide-Empty Modes**: Maintains an empty workspace ahead of your open windows in dynamic mode, or hides empty dots completely with `hideEmptyWorkspaces`.
- **🚨 Urgent & Scratchpad Indicators**: Highlights urgent workspaces with your theme's urgent color and shows an outlined dot whenever a Hyprland special/scratchpad workspace holds windows.
- **🪟 Interactive Overview & Quick Settings Popup**: Right-click the widget to switch the active workspace layout (`Tiling`, `Scrolling`, `Floating`), jump directly to any open window, or toggle bar appearance options live.
- **🎨 Theme-Synced Accent & Contrast**: Inherits your active Omarchy theme's accent (`Color.accent`) and urgent (`Color.urgent`) colors, automatically adapting pill text contrast for both light and dark themes.
- **🔄 Omarchy-Native Motion & Scaling**: Uses `Style.duration()`, `Style.easeOut`, and `Style.spaceReal()` so toggling animations or changing display text size works out of the box.
- **🧭 Horizontal & Vertical Bar Support**: Adapts automatically for `top`, `bottom`, `left`, and `right` bar placements.
- **🖱️ Rich Pointer & Touchpad Navigation**:
  - **Left-Click** any dot or pill to focus that workspace (or click the scratchpad dot to toggle your special workspace).
  - **Middle-Click** any dot to silently move the focused window to that workspace.
  - **Right-Click** anywhere on the widget to open the workspace overview & quick-settings popup.
  - **Scroll Wheel / Touchpad** over the widget to step smoothly through visible workspaces.
- **🌐 Localized Tooltips & Labels**: Uses `Commons.Translations` (`i18n/`) and `I18n.formatNumber` for language-aware window counts and labels.
- **🚀 Zero External Dependencies**: Pure declarative QML + `Hyprland.dispatch` with zero background polling loops.

---

## 📦 Installation

### Option 1: Via Omarchy CLI (Recommended)

Add and enable the plugin using the Omarchy CLI:

```bash
omarchy plugin add https://github.com/m7sh/mush.workspace.git --enable
```

### Option 2: Manual Clone

Clone this repository into your Omarchy plugins directory:

```bash
git clone https://github.com/m7sh/mush.workspace.git ~/.config/omarchy/plugins/mush.workspaces
```

Add the widget to your bar layout in `~/.config/omarchy/shell.json`:

```json
{
  "bar": {
    "layout": {
      "left": [
        { "id": "omarchy.menu" },
        { "id": "mush.workspaces" }
      ]
    }
  }
}
```

Then reload the shell:

```bash
omarchy restart shell
```

---

## ⚙️ Configuration

You can customize the widget via the right-click popup or in `~/.config/omarchy/shell.json` under the `mush.workspaces` entry:

```json
{
  "id": "mush.workspaces",
  "dynamic": true,
  "minWorkspaces": 2,
  "maxWorkspaces": 10,
  "dotSize": 7,
  "pillWidth": 24,
  "spacing": 6,
  "showNumbers": false,
  "showLayoutIcon": false,
  "showSpecial": true,
  "hideEmptyWorkspaces": false,
  "clickActiveToCycleLayout": false,
  "style": "theme"
}
```

### Configuration Options

| Option | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `dynamic` | Boolean | `true` | Enables dynamic workspace scaling (automatically creates/shows an empty next workspace). |
| `minWorkspaces` | Number | `2` | Minimum number of workspace dots to display on the bar. |
| `maxWorkspaces` | Number | `10` | Maximum number of workspace dots allowed. |
| `dotSize` | Number | `7` | Base diameter of inactive workspace dots (scaled with display text size). |
| `pillWidth` | Number | `24` | Base length of the active workspace pill (scaled with display text size). |
| `spacing` | Number | `6` | Base spacing between adjacent workspace dots and the pill. |
| `showNumbers` | Boolean | `false` | When `true`, displays workspace slot numbers inside the dots and active pill. |
| `showLayoutIcon` | Boolean | `false` | When `true`, displays the active workspace's layout glyph (tiling, scrolling, or floating) inside the active pill. |
| `showSpecial` | Boolean | `true` | When `true`, shows an outlined dot whenever a Hyprland special/scratchpad workspace has windows. |
| `hideEmptyWorkspaces` | Boolean | `false` | When `true`, hides empty workspace dots while keeping active, occupied, and urgent workspaces visible. |
| `clickActiveToCycleLayout` | Boolean | `false` | When `true`, left-clicking the already-active pill cycles the workspace layout mode. |
| `style` | String | `"theme"` | Color style preset: `"theme"` (uses active theme accent), `"foreground"` / `"gnome"` / `"white"` (uses bar foreground text color). |
| `activeColor` | String | `""` | Custom color override for the active pill (e.g. `"#a855f7"`, `"accent"`, `"foreground"`, or `"white"`). |

---

## 🎮 Controls

| Action | Control |
| :--- | :--- |
| **Switch Workspace** | Left-Click on any workspace dot or pill |
| **Toggle Scratchpad** | Left-Click on the outlined scratchpad dot |
| **Move Focused Window** | Middle-Click on any workspace dot or pill |
| **Workspace Popup & Settings** | Right-Click anywhere on the widget |
| **Previous / Next Workspace** | Scroll Wheel / Touchpad swipe over the widget |
| **Inspect Windows & Layout** | Hover over any dot/pill for window count & layout tooltip |

---

## 🔄 Updating

If you installed via `omarchy plugin add` or cloned into `~/.config/omarchy/plugins/mush.workspaces`:

```bash
omarchy plugin update mush.workspaces
```

This pulls the latest changes, shows the diff, validates the manifest, and reloads the shell plugin automatically.

---

## 🗑️ Removal

To disable the widget (restores `omarchy.workspaces`):

```bash
omarchy plugin disable mush.workspaces
```

To completely uninstall and remove the plugin:

```bash
omarchy plugin remove mush.workspaces
```

Or manually remove `{ "id": "mush.workspaces" }` from `~/.config/omarchy/shell.json`, delete the `~/.config/omarchy/plugins/mush.workspaces` directory, and run `omarchy restart shell`.

---

## 📋 Requirements

- [Omarchy Linux](https://omarchy.org/) (Hyprland + Quickshell)
- No external runtime packages or build steps required.

---

## 📄 License

[MIT License](LICENSE) © 2026 mush
