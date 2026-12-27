# Rex

One `:rex:` icon for activity reported by panes on the connected [Rex](https://www.superlogical.com/rex) server. It uses `sketchybar-app-font`, the Rex CLI (tested with 1.0.1), and no macOS Accessibility permission.

| Rex icon color | Meaning |
| --- | --- |
| Normal bar color | No new activity to check. |
| Amber | A pane is waiting for input, permission, or credentials. |
| Pink | A pane reported an error. |
| Green | A pane reported that it finished. |
| Muted gray | The CLI or its server is unavailable. The plugin never starts the server. |

Click the icon to open Rex. Right-click and select **Mark Rex activity seen** to acknowledge the reports in Barman without changing anything in Rex. Until acknowledged, a report stays highlighted while it is current. Waiting takes priority over errors, then completions. A new report can light the icon again.

Barman tracks this activity locally while the plugin is running; Rex's CLI does not expose the app's read/unread state. At startup, existing requests for input are shown, but old errors and completions are ignored. The plugin polls placed terminal panes and can miss reports that are replaced between polls. It does not read pane output or display report titles and messages.

## Setup

Install `sketchybar-app-font` and the Rex CLI, then run:

```sh
barman plugin install github:olisikh/barman-plugins/rex
```

```toml
[plugins.rex]
refresh_interval = 3 # seconds; minimum 1
# rex_path = "/opt/homebrew/bin/rex" # optional; otherwise uses PATH or the Rex.app bundle
```
