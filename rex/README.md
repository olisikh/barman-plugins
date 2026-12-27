# Rex

One icon for [Rex](https://www.superlogical.com/rex) program activity on this Mac:

| Icon | Meaning |
| --- | --- |
| Terminal | Rex is quit or its Dock icon has no unread activity. |
| Amber badged bell | A pane is waiting for input, finished, or failed and Rex hasn't marked it seen. |
| Muted slashed bell | Barman can't read the badge. Check Accessibility and Rex's Dock icon settings. |

Click the icon to open Rex. Barman mirrors Rex's Dock badge and never marks activity seen itself. No notification text is read or displayed.

## Setup

1. In Rex, enable **Settings → Notifications → Program Activity → Badge Dock icon**, including the activity types you want to see. Keep Rex's Dock icon enabled under **General → App Icon**.
2. In macOS **System Settings → Privacy & Security → Accessibility**, allow the Barman executable running the bar. For a CLI launch, macOS may attribute the request to the terminal or launcher. Restart the bar if permission changes aren't picked up. The plugin does not request permission on its own.
3. Install the plugin:

   ```sh
   barman plugin install github:olisikh/barman-plugins/rex
   ```

Rex's local Dock badge is the source of truth, so this covers the sessions shown by Rex.app, including any connected remote sessions whose activity it badges. The `rex` CLI is not required.

```toml
[plugins.rex]
refresh_interval = 3   # seconds; minimum 1
unread_color = "#f9e2af"
```
