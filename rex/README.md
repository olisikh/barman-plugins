# Rex

One Rex icon for activity reported by panes on the connected [Rex](https://www.superlogical.com/rex) server. The icon is hidden when Rex.app isn't running. The plugin uses the Rex CLI (tested with 1.0.1) and needs no macOS Accessibility permission.

A red dot at the top right means a pane is waiting for input, reported an error, or finished. The Rex glyph keeps its usual color. A muted glyph means the CLI or its server is unavailable; the plugin never starts the server.

Click the icon to open Rex. Right-click and select **Mark Rex activity seen** to clear the dot without changing anything in Rex. The dot stays visible while any unacknowledged report is still current, and a new report can bring it back.

Barman tracks this activity locally while the plugin is running; Rex's CLI does not expose the app's read/unread state. At startup, existing requests for input are shown, but old errors and completions are ignored. The plugin polls placed terminal panes and can miss reports that are replaced between polls. It does not read pane output or display report titles and messages.

## Setup

Install a `sketchybar-app-font` build that maps the Rex glyph to `U+EC4B` (tested with 3.0.46) and install the Rex CLI, then run:

```sh
barman plugin install github:olisikh/barman-plugins/rex
```

```toml
[plugins.rex]
refresh_interval = 3 # seconds; minimum 1
# rex_path = "/opt/homebrew/bin/rex" # optional; otherwise uses PATH or the Rex.app bundle
```
