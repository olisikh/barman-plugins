# front-app.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the frontmost macOS application's icon and name. Icons use `sketchybar-app-font` ligatures and refresh while the frontmost application changes.

```sh
barman plugin install github:olisikh/barman-plugins/front-app
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `1` | Seconds between frontmost app checks |

The item defaults to a white foreground and 13pt text. It declares the `sketchybar-app-font` glyph font at 13pt for application icons; install that font for the icons to render correctly. Override appearance with Barman item styles.

Pinned checkouts can be reused offline.
