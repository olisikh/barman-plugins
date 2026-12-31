# front-app.barman

A [Barman](https://github.com/olisikh/barman) plugin that shows the frontmost macOS application's icon and name. Icons are bundled monochrome PNG glyphs derived from `sketchybar-app-font`, so the plugin does not require that font to be installed. The item refreshes while the frontmost application changes.

```sh
barman plugin install github:olisikh/barman-plugins/front-app
```

## Settings

| Key | Default | Description |
| --- | --- | --- |
| `refresh_interval` | `1` | Seconds between frontmost app checks |

The item defaults to a white foreground, 13pt text, and 2pt vertical / 6pt horizontal item padding. The app icon is a 16pt `app-icon` image node; override its appearance with Barman item styles.

Pinned checkouts can be reused offline.
